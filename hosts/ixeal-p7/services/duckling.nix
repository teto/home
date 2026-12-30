# Duckling (http://duckling.p7.ixeal.local): convert documents with docling and look at the results.
#
# It runs its own docling: it neither uses docling-serve nor shows the documents converted there.
# There are no accounts: everyone on the LAN sees the same history.
{ lib, pkgs, ... }:
let
  port = 5002; # 5001 is docling-serve
  stateDir = "/var/lib/duckling";
in
{
  systemd.services.duckling = {
    description = "Duckling, web UI for docling";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ]; # models are downloaded on first use
    wantedBy = [ "multi-user.target" ];

    environment = {
      DUCKLING_STATE_DIR = stateDir;
      FLASK_ENV = "production";
      # nginx: rate limit per client instead of globally
      DUCKLING_TRUSTED_PROXIES = "1";

      HOME = stateDir;
      XDG_CACHE_HOME = "${stateDir}/cache";
      HF_HOME = "${stateDir}/cache/huggingface";
      EASYOCR_MODULE_PATH = "${stateDir}/cache/easyocr";
      MPLCONFIGDIR = "${stateDir}/cache/matplotlib";
    };

    serviceConfig = {
      # jobs are kept in memory: a single worker, with threads for the concurrency
      ExecStart = lib.concatStringsSep " " [
        (lib.getExe pkgs.duckling)
        "--bind 127.0.0.1:${toString port}"
        "--workers 1"
        "--threads 8"
        "--timeout 300"
      ];
      DynamicUser = true;
      StateDirectory = "duckling";
      StateDirectoryMode = "0700";
      UMask = "0077";
      Restart = "on-failure";
      RestartSec = "30s";

      # no GPU: leave its memory to llama.cpp and docling-serve
      PrivateDevices = true;
      # to avoid bringing down other processes
      MemoryMax = "12G";

      NoNewPrivileges = true;
      ProtectHome = true;
      ProtectKernelTunables = true;
      ProtectControlGroups = true;
      RestrictAddressFamilies = [
        "AF_INET"
        "AF_INET6"
        "AF_UNIX"
      ];
    };
  };

  services.nginx.virtualHosts.duckling = {
    # same names as the other services, see nginx.nix
    serverAliases = [
      "duckling.p7.ixeal.local"
      "duckling.p7"
    ];
    root = pkgs.duckling.frontend;
    locations."/".tryFiles = "$uri $uri/ /index.html";
    locations."/api" = {
      proxyPass = "http://127.0.0.1:${toString port}";
      extraConfig = "proxy_read_timeout 300s;";
    };
  };
}
