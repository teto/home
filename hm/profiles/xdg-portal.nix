{
  lib,
  pkgs,
  config,
  ...
}:

{
  xdg.portal = {
    enable = true;
    extraPortals = [
      pkgs.xdg-desktop-portal-wlr
      pkgs.xdg-desktop-portal-gtk
      # big but might be necessary for flameshot ? and nextcloud-client
      pkgs.kdePackages.xdg-desktop-portal-kde
      pkgs.xdg-desktop-portal-gnome # necessary for flameshot
    ];

    # config.hyprland.default = [ "wlr" "gtk" ];
    config = {
      #         # Use xdg-desktop-portal-gtk for every portal interface...
      # default=gtk
      common.default = "*";
      sway = {
        default = [
          "wlr"
          "gtk"
        ];
        "org.freedesktop.impl.portal.Screenshot" = [ "wlr" ];
        # ... except for the ScreenCast interface
        "org.freedesktop.impl.portal.ScreenCast" = [ "wlr" ]; # gnome
        "org.freedesktop.impl.portal.Secret" = [
          "oo7-portal"
          "gnome-keyring"
        ];
      };
    };
  };
}
