# Uptime Kuma (http://uptime.monitoring.ixeal.local, see nginx.nix).
#
# Uptime Kuma keeps its monitors in its database (edited from the web UI). To declare them here,
# AutoKuma creates and updates the monitors listed below through Kuma's API.
#
# One-time setup:
#   1. open the web UI and create the admin account
#   2. on this host, store its credentials outside the Nix store:
#        sudo install -m 600 /dev/stdin /etc/autokuma.env <<EOF
#        AUTOKUMA__KUMA__USERNAME=admin
#        AUTOKUMA__KUMA__PASSWORD=...
#        EOF
#   3. sudo systemctl restart autokuma
# Until /etc/autokuma.env exists, autokuma is skipped (the unit's condition is not met).
{
  config,
  lib,
  pkgs,
  ...
}:
let
  kumaPort = config.services.uptime-kuma.settings.PORT;

  # One file per monitor: AutoKuma uses the file name as the monitor's id.
  monitors = {
    nutrixeal = {
      type = "http";
      name = "nutrixeal.fr";
      url = "https://nutrixeal.fr";
      interval = 60;
      expiry_notification = true; # warn before the TLS certificate expires
    };
    p7 = {
      type = "ping";
      name = "p7";
      hostname = "192.168.6.70";
      interval = 60;
    };
    spark = {
      type = "ping";
      name = "spark";
      hostname = "192.168.6.71";
      interval = 60;
    };
  };

  staticMonitors = pkgs.linkFarm "autokuma-static-monitors" (
    lib.mapAttrsToList (id: monitor: {
      name = "${id}.json";
      path = pkgs.writeText "${id}.json" (builtins.toJSON monitor);
    }) monitors
  );
in
{
  services.uptime-kuma = {
    enable = true;
    # loopback only (module default), nginx is the entry point
  };

  systemd.services.autokuma = {
    description = "AutoKuma: declarative Uptime Kuma monitors";
    after = [ "uptime-kuma.service" ];
    requires = [ "uptime-kuma.service" ];
    wantedBy = [ "multi-user.target" ];

    unitConfig.ConditionPathExists = "/etc/autokuma.env";

    environment = {
      AUTOKUMA__KUMA__URL = "http://127.0.0.1:${kumaPort}";
      AUTOKUMA__DOCKER__ENABLED = "false";
      AUTOKUMA__STATIC_MONITORS = "${staticMonitors}";
      AUTOKUMA__DATA_PATH = "/var/lib/autokuma";
      HOME = "/var/lib/autokuma";
    };

    serviceConfig = {
      ExecStart = lib.getExe pkgs.autokuma;
      EnvironmentFile = "/etc/autokuma.env";
      DynamicUser = true;
      StateDirectory = "autokuma";
      Restart = "on-failure";
      RestartSec = 30;
    };
  };
}
