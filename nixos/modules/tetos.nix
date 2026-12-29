{
  config,
  lib,
  pkgs,
  secrets,
  ...
}:
let
  cfg = config.tetos;
in
{
  options = {
    tetos = {
      withSecrets = lib.mkEnableOption "withSecrets";
      # enableYubikey = lib.mkEnableOption "yubikey";
      # one for wireguard
      # secretsFolder = lib.mkOption {
      #   default = false;
      #   type = lib.types.str;
      #   description = ''
      #     Whether to enable Fish integration.
      #   '';
      # };

      allowUpnp = lib.mkEnableOption "allowUpnp";
      remoteBuilder = lib.mkEnableOption "Remote builder";

      server = lib.mkOption {
        default = { };
        description = "Server-specific settings.";
        type = lib.types.submodule {
          options = {
            enable = lib.mkEnableOption "server";

            notificationEmail = lib.mkOption {
              type = lib.types.nullOr (lib.types.strMatching "[^@[:space:]]+@[^@[:space:]]+");
              default = null;
              example = "admin@example.com";
              description = "Email address that receives the server notifications.";
            };
          };
        };
      };
    };
  };

  config = lib.mkMerge [
    {
      # @ => systemd template
      /*
        <service_name>@<argument>.service
        %i passes the argument, specially formatted (escaped)
        %I passes the argument verbatim without escaping

        The script can use:
        - MONITOR_UNIT
        - "$MONITOR_SERVICE_RESULT"
        - "$MONITOR_EXIT_CODE"
        - "$MONITOR_EXIT_STATUS"
        - "$MONITOR_INVOCATION_ID"
      */
      systemd.services."send-mail-to-teto@" = {
        description = "Send a mail about the result of %i";

        unitConfig = {
          # StartLimitIntervalSec = 0;
          PropagatesStopTo = "";
          PropagatesReloadTo = "";
        };

        serviceConfig =
          let
            recipient =
              if cfg.server.notificationEmail != null then cfg.server.notificationEmail else secrets.jakku.email;
          in
          {
            User = "teto"; # to access teto's msmtp config
            Type = "oneshot";
            SyslogIdentifier = "notify-%i";
            ExecStart = ''${lib.getExe pkgs.tetos-send-mail-failure} ${recipient} "${config.networking.hostName}: %i"'';
          };
      };
    }

    (lib.mkIf cfg.allowUpnp {
      # SSDP discovery probes should target  o
      networking.firewall.allowedUDPPorts = [ 1900 ];
    })
  ];
}
