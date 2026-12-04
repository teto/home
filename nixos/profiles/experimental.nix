{
  ...
}:

{

  # password
  services.rosec.enable = true;
  # services.oo7

  # solaar does that as well
  programs.openlogi.enable = true;

  # check it doesnt conflict with home-manager variables
  xdg.directories.enable = true;
  # xdg.directories.config-home = ...

  # better output at start !
  # services.bootvine.enable = true;

  # conflicts with postgresql
  # services.ghostfolio.enable = true;


  # needs to set domain as well
  # services.gradient.enable = true;

  # experimental
  services.voxinput = {
    enable = true;
    environment = {
      # OPENAI_WS_BASE_URL =
      VOXINPUT_LANG = "fr";
    };
  };

  # not merged yet
  virtualisation.libvirtd.qemu.user = "teto";
}
