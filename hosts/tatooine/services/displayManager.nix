/*
  Type the LUKS passphrase once at boot, then get logged in automatically.

  - lemurs (0.4.0) has no autologin: its `autologin` setting is ignored and
    nixpkgs asserts that it is incompatible with displayManager.autoLogin.
  - GDM's `gdm-autologin` PAM service includes pam_gdm.so, which reads the
    passphrase systemd-cryptsetup cached in the kernel keyring ("cryptsetup" key,
    systemd initrd) and hands it to pam_gnome_keyring, so the keyring is unlocked
    too — provided teto's login password == the LUKS passphrase.
  - The cached key expires ~2.5 minutes after unlock, which autologin easily beats.
*/
{ lib, pkgs, ... }:
let
  # same launcher lemurs used (/etc/lemurs/wayland/sway-systemd)
  swaySystemd = pkgs.writeShellScript "sway-systemd" ''
    ${pkgs.dbus}/bin/dbus-update-activation-environment --systemd --all
    exec systemctl start --user --wait sway-session.service
  '';

  swaySystemdSession =
    (pkgs.writeTextDir "share/wayland-sessions/sway-systemd.desktop" ''
      [Desktop Entry]
      Name=Sway (systemd)
      Comment=sway started via the sway-session user unit
      Exec=${swaySystemd}
      Type=Application
    '').overrideAttrs
      { passthru.providedSessions = [ "sway-systemd" ]; };
in
{
  lemurs.enable = lib.mkForce false;

  gdm.enable = true;

  sessionPackages = [ swaySystemdSession ];
  defaultSession = "sway-systemd";

  autoLogin = {
    enable = true;
    user = "teto";
  };
}
