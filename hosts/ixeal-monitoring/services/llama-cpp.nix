# Prometheus scrapes the metrics of the llama.cpp servers (router mode, `metrics = true`).
# llama.cpp cannot push metrics, so this host pulls them.
#
# In router mode /metrics belongs to each model: GET /metrics?model=<name>. Without autoload=false,
# every scrape would load the model, so each model is a target scraped with autoload=false:
# a model that isn't loaded answers 400, and its `up` is 0 (it doubles as a "loaded" indicator).
{ lib, ... }:
let
  servers = {
    # hosts/wsl/services/llamacpp.nix: listens on the LAN
    spark = {
      address = "192.168.6.71:9931";
      # TODO fetch names automatically
      # models = builtins.attrNames (import ../../wsl/services/llama-models.nix lib);
      models = [ "qwen3-35b-a3b-mtp-moe" ];
    };

    # hosts/ixeal-p7/services/llamacpp.nix: llama-server only listens on 127.0.0.1:9931,
    # so it is scraped through p7's nginx, which picks the vhost from the Host header
    # (hence the name, see networking.hosts below).
    p7 = {
      address = "llama.p7.ixeal.local:80";
      models = [
        "gemma4-12b"
        "qwen3-35b-a3b-mtp-moe"
        "qwen3-14b-dense"
        "embedding-gemma-300"
      ];
    };
  };
in
{
  services.prometheus.scrapeConfigs = [
    {
      job_name = "llama-cpp";
      metrics_path = "/metrics";
      params.autoload = [ "false" ];
      scrape_interval = "15s";
      static_configs = lib.concatLists (
        lib.mapAttrsToList (
          host: server:
          map (model: {
            targets = [ server.address ];
            labels = { inherit host model; };
          }) server.models
        ) servers
      );
      relabel_configs = [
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
  ];
}
