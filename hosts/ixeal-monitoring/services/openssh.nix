{ flakeSelf, pkgs, lib, ...}:
{


  imports = [
    flakeSelf.nixosProfiles.openssh
  ];
  services.openssh = {
    enable = true;
    ports = [ 12666 ];
  };

}
