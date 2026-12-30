{
  ...
}:

{

  # password

  services.rosec.enable = false;
  # oo7 is the new one used by gnome, we should probably enable it
  # services.oo7

  # solaar does that as well
  # logitech mx3 mouse handler
  programs.openlogi.enable = true;

  programs.dux-calendar = {
    enable = true;
    systemd.enable = true;
  };

  # check it doesnt conflict with home-manager variables
  xdg.directories.enable = true;
  # xdg.directories.config-home = ...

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
