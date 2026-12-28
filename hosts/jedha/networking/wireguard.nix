/*
  https://wiki.nixos.org/wiki/WireGuard
  sudo networkctl up wg
  https://github.com/PaulGrandperrin/nix-systems/blob/main/nixosModules/shared/wireguard.nix
*/

{
  config,
  lib,
  # pkgs,
  secretsFolder,
  # secrets,
  withSecrets ? false,
  ...
}:
{

  interfaces = lib.optionalAttrs withSecrets {
    # "wg" is the network interface name, the same as tetos.wireguard (they merge).
    wg = lib.mkWireguardPeer {
      id = 3;
      privateKeyFile = "${secretsFolder}/wireguard/${config.networking.hostName}-wg.key";
    };
  };
}
