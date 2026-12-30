{
  flakeSelf,
  config,
  lib,
  secretsFolder,
  withSecrets,
  ...
}:
# mkMerge rather than `//`: `attrs // lib.mkIf ...` yields a bare mkIf and drops attrs
lib.mkMerge [
  {
    allowUpnp = true;
  }

  (lib.mkIf config.tetos.withSecrets {
    wireguard = {
      enable = true;
      id = 2;
      publicKey = "HPrWcZUuJMsxc+qDrN08IC9GJoy/c1UofmvmTC/bm3U=";
      privateKeyFile = "${secretsFolder}/wireguard/${config.networking.hostName}-wg.key";
      peers = [
        flakeSelf.nixosConfigurations.neotokyo
      ];

      # neotokyo's hickory-dns (VPN only) answers for the VPN zones (vpn, vps, ...)
      dns = {
        servers = [ (lib.wireguard.mkPeerIp lib.wireguard.serverPeer.id) ];
        domains = map (z: "~${z}") (lib.unique (map (h: h.zone) lib.wireguard.vpnHosts));
      };
    };
  })
]
