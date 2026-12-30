/*
  wg0 managed by wg-quick (systemd unit wg-quick-wg0), replacing tetos.wireguard.
  Tatooine's id/keys still live in ../tetos.nix (tetos.wireguard).

  sudo systemctl restart wg-quick-wg0
*/
{
  config,
  lib,
  flakeSelf,
  withSecrets,
  ...
}:
let
  wg = config.tetos.wireguard;
  inherit (lib.wireguard) mkPeerIp wgNetwork serverPeer;
  neotokyo = flakeSelf.nixosConfigurations.neotokyo.config.tetos.wireguard;
in
lib.optionalAttrs withSecrets {
  # interfaces.wg0 = {
  #   address = [ "${mkPeerIp wg.id}/24" ];
  #   listenPort = 51820; # matches networking.firewall.allowedUDPPorts
  #   inherit (wg) privateKeyFile;
  #
  #   peers = [
  #     {
  #       # neotokyo, the hub: route the whole VPN subnet through it
  #       inherit (neotokyo) publicKey;
  #       allowedIPs = [ wgNetwork ];
  #       inherit (serverPeer) endpoint;
  #       # keep NAT mappings alive
  #       persistentKeepalive = 25;
  #     }
  #   ];
  # };
}
