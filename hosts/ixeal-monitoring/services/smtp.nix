# Outgoing mail for the services of this host: Postfix on loopback, no authentication needed,
# relaying to Brevo. It receives no mail from the network.
#
#   Grafana, Uptime Kuma, Gatus, sendmail --> 127.0.0.1:25 --> smtp-relay.brevo.com:587
#
# The relay is needed because outgoing port 25 is blocked on this network.
#
# The sender (the mailbox below) must be a verified sender, or belong to an authenticated domain, in Brevo.
# The credentials come from secrets.ixeal, so they end up in the Nix store, readable by the users of this host.
# When the relay refuses a mail temporarily, it stays in the queue (`mailq`), up to 5 days.
#
# Uptime Kuma: add an "Email (SMTP)" notification in the web UI with host 127.0.0.1, port 25,
# no username/password, and the mailbox as the "From" address.
{
  config,
  lib,
  pkgs,
  secrets,
  ...
}:
let
  mailbox = secrets.accounts.mail.ixeal.address;
  relay = "[smtp-relay.brevo.com]:587";

  relayCredentials = pkgs.writeText "postfix-relay-credentials" ''
    ${relay} ${secrets.ixeal.brevo-username}:${secrets.ixeal.brevo-smtp-key}
  '';

  # Brevo only accepts verified senders: rewrite this host's local addresses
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
      smtp_sasl_password_maps = "texthash:${relayCredentials}";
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
