{ withSecrets, secrets, ... }:
{
  enable = withSecrets;
  profiles = {
        workstation = {
          name = "Preprod";
          protocol = "RDP";
          server = secrets.ixeal.preprod.url;
          username = secrets.ixeal.preprod.login;
          quality = 9;
        };
  };

}
