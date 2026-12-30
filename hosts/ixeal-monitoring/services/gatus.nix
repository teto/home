# Gatus (http://gatus.monitoring.ixeal.local, see nginx.nix).
#
# Unlike Uptime Kuma, both the monitors and the alerts are declared here, the UI is read-only.
# Alerts are mailed through the local Postfix, see smtp.nix.
# https://github.com/TwiN/gatus#configuration
{ lib, secrets, ... }:
let
  mailbox = secrets.accounts.mail.ixeal.address;

  # Redirects are followed: the status is the one of the final page (e.g. /login).
  mkHttpEndpoint =
    args:
    {
      interval = "60s";
      alerts = [ { type = "email"; } ];
    }
    // args
    // {
      conditions = [
        "[STATUS] == 200"
      ]
      # 14 days
      ++ lib.optional (
        lib.hasPrefix "https://" args.url && !(args.client.insecure or false)
      ) "[CERTIFICATE_EXPIRATION] > 336h";
    };
in
{
  services.gatus = {
    enable = true;

    settings = {
      web = {
        address = "127.0.0.1"; # nginx is the entry point
        port = 8085;
      };

      storage = {
        type = "sqlite";
        path = "/var/lib/gatus/data.db";
      };

      alerting.email = {
        from = mailbox;
        to = mailbox;
        host = "127.0.0.1";
        port = 25;
        default-alert = {
          failure-threshold = 3;
          success-threshold = 2;
          send-on-resolved = true;
        };
      };

      endpoints = map mkHttpEndpoint [
        {
          name = "nutrixeal.fr";
          group = "nutrixeal";
          url = "https://nutrixeal.fr";
        }
        {
          name = "intranet";
          group = "nutrixeal";
          url = "https://nutrixeal.intranet";
        }
        {
          name = "intranet-preprod";
          group = "nutrixeal";
          url = "https://srv-intranet-t.ixeal.local";
          # its certificate is issued for another host name
          client.insecure = true;
        }
        {
          name = "open-webui";
          group = "p7";
          url = "http://open-webui.p7.ixeal.local/health";
        }
        {
          name = "docling";
          group = "p7";
          url = "http://docling.p7.ixeal.local/health";
        }
      ];
    };
  };
}
