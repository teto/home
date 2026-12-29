# Outgoing mail for the services of this host: Postfix on loopback, no authentication needed,
# relaying to Microsoft 365. It receives no mail from the network.
#
#   Grafana, Uptime Kuma, sendmail --> 127.0.0.1:25 --> smtp.office365.com:587
#
# The relay is needed because outgoing port 25 is blocked on this network.
#
# One-time setup (in bash, fish has no heredocs): store the mailbox credentials on this host, outside the Nix store
# (USER is the mailbox, which must have "Authenticated SMTP" enabled in Microsoft 365):
#   sudo install -m 600 /dev/stdin /etc/postfix-relay-credentials <<'EOF'
#   [smtp.office365.com]:587 USER:PASSWORD
#   EOF
#   sudo systemctl reload postfix && sudo postqueue -f
# Until then, mails stay in the queue (`mailq`), up to 5 days.
#
# Uptime Kuma: add an "Email (SMTP)" notification in the web UI with host 127.0.0.1, port 25,
# no username/password, and the mailbox as the "From" address.
# https://support.microsoft.com/en-us/outlook/pop-imap-and-smtp-settings-for-outlook-com
{
  config,
  lib,
  pkgs,
  secrets,
  ...
}:
let
  mailbox = secrets.accounts.mail.ixeal.address;
  relay = "[smtp.office365.com]:587";

  # Microsoft 365 refuses senders other than the mailbox: rewrite this host's local addresses
  # (root@monitoring.ixeal.local...). Recipients elsewhere are left alone.
  genericMap = pkgs.writeText "postfix-generic" ''
    /@${lib.escapeRegex config.networking.hostName}(${lib.escapeRegex ".${config.networking.domain}"})?$/ ${mailbox}
  '';
in
{
  services.postfix = {
    enable = true;
    rootAlias = mailbox;

    settings.main = {
      myhostname = config.networking.fqdn;
      inet_interfaces = "loopback-only";
      mynetworks = [
        "127.0.0.0/8"
        "[::1]/128"
      ];

      relayhost = [ relay ];
      smtp_tls_security_level = "secure"; # the password goes through: check the certificate
      smtp_sasl_auth_enable = true;
      smtp_sasl_security_options = "noanonymous";
      # texthash: plain text file, no need to run postmap
      smtp_sasl_password_maps = "texthash:/etc/postfix-relay-credentials";
      smtp_generic_maps = "regexp:${genericMap}";
    };
  };

  services.grafana.settings.smtp = {
    enabled = true;
    host = "127.0.0.1:25";
    from_address = mailbox;
    from_name = "Grafana (${config.networking.hostName})";
  };
}
