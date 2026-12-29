{
  config,
  lib,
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

  config = lib.mkIf cfg.allowUpnp {
    # SSDP discovery probes should target  o
    networking.firewall.allowedUDPPorts = [ 1900 ];
  };
}
