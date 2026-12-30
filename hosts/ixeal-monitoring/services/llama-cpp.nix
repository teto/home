# Prometheus scrapes the metrics of the llama.cpp servers (router mode, `metrics = true`).
# llama.cpp cannot push metrics, so this host pulls them.
#
# Targets are derived from the other hosts' configurations (flakeSelf.nixosConfigurations):
# address, port, nginx vhost and models all come from there, so redeploying this host picks up
# their changes. Their configs must not read this one in return (infinite recursion).
#
# In router mode /metrics belongs to each model: GET /metrics?model=<name>. Without autoload=false,
# every scrape would load the model, so each model is a target scraped with autoload=false:
# a model that isn't loaded answers 400, and its `up` is 0 (it doubles as a "loaded" indicator).
{
  lib,
  flakeSelf,
  secrets,
  ...
}:
let
  # nixosConfigurations to scrape, and their LAN address when their config doesn't hold it
  scrapedHosts = {
    ixeal-p7 = null;
    ixeal-spark = "192.168.6.71"; # WSL: its address isn't in its config
  };

  # models clients request by their HF cache name: the router serves them too, but they
  # aren't in the presets file
  extraModels = {
    ixeal-p7 = [ "unsloth/Qwen3.6-35B-A3B-MTP-GGUF:Q8_K_XL" ];
  };

  # keys of the servers that require one
  apiKeys = {
    ixeal-p7 = secrets.accounts.ixeal.p7-llama-api-key;
  };

  isLoopback = host: host == "127.0.0.1" || host == "localhost" || host == "::1";

  # first static IPv4 address of the host, by interface name
  ipOf =
    cfg:
    let
      addrs = lib.concatMap (i: i.ipv4.addresses) (lib.attrValues cfg.networking.interfaces);
    in
    if addrs == [ ] then null else (lib.head addrs).address;

  # the [sections] of the router's presets file, i.e. its model names ("*" holds the defaults)
  modelsOf =
    preset:
    let
      sections = lib.concatMap (
        line:
        let
          m = builtins.match "[[](.+)[]]" line;
        in
        lib.optional (m != null) (lib.head m)
      ) (lib.splitString "\n" preset.text);
    in
    lib.remove "*" sections;

  mkServer =
    name: ipOverride:
    let
      cfg = flakeSelf.nixosConfigurations.${name}.config;
      settings = cfg.services.llama-cpp.settings;
      ip = if ipOverride != null then ipOverride else ipOf cfg;
      # llama-server only on loopback (p7): go through the host's nginx, which picks the vhost
      # from the Host header, so scrape its name (resolved by networking.hosts below)
      viaNginx = isLoopback (settings.host or "127.0.0.1");
      vhost = lib.head cfg.services.nginx.virtualHosts.llamacpp.serverAliases;
    in
    {
      inherit name ip viaNginx vhost;
      apiKey = apiKeys.${name} or null;
      host = cfg.networking.hostName;
      address = if viaNginx then "${vhost}:80" else "${ip}:${toString settings.port}";
      models = lib.unique (modelsOf settings.models-preset ++ extraModels.${name} or [ ]);
    };

  servers = lib.mapAttrsToList mkServer scrapedHosts;
in
{
  # don't depend on the LAN DNS for the nginx vhost names
  networking.hosts = lib.mkMerge (
    map (s: { ${s.ip} = [ s.vhost ]; }) (lib.filter (s: s.viaNginx) servers)
  );

  # one job per server, as credentials are set per job
  services.prometheus.scrapeConfigs = map (
    s:
    {
      job_name = "llama-cpp-${s.name}";
      metrics_path = "/metrics";
      params.autoload = [ "false" ];
      scrape_interval = "15s";
      static_configs = map (model: {
        targets = [ s.address ];
        labels = {
          inherit (s) host;
          inherit model;
        };
      }) s.models;
      relabel_configs = [
        {
          # keep a single job label for all the servers
          target_label = "job";
          replacement = "llama-cpp";
        }
        {
          # pass the target's model label as the ?model= query parameter
          source_labels = [ "model" ];
          target_label = "__param_model";
        }
        {
          # targets of a host share the same address: tell them apart in `instance`
          source_labels = [
            "host"
            "model"
          ];
          separator = "/";
          target_label = "instance";
        }
      ];
    }
    // lib.optionalAttrs (s.apiKey != null) {
      authorization.credentials = s.apiKey;
    }
  ) servers;
}
