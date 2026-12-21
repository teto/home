{ flakeSelf, ...}:
{


  imports = [
    flakeSelf.nixosProfiles.openssh
  ];
  services.openssh = {
    enable = true;
    ports = [ 12666 ];
    settings = {
      LogLevel = "VERBOSE";
      KbdInteractiveAuthentication = false;
      PasswordAuthentication = false;
      PermitRootLogin = "no";
      X11Forwarding = false;
    };
  };

}
