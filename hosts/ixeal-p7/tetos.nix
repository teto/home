{ lib, secrets,  config, ... }:
{

  tetos.server = {
    enable = true;
    notificationEmail = lib.mkIf config.tetos.withSecrets secrets.accounts.mail.ixeal.address;
  };
}
