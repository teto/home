{ secrets, ... }:
let
  # my_conf = head (builtins.filter (e: e.hostname == my_hostname) peers);
  wgNetwork = "10.100.0.0/24";

  # Each peer can handle traffic destined for a certain IP range. This range is called AllowedIP.
  # Allowed IPs should be unique to each peer. If there are peers whose allowed IPs overlap, traffic will only reach one of them.

  # TODO push its own DNS ?
  serverPeer = {
    # neotokyo
    id = 1;
    publicKey = "1uhd6iscyFt68twrVz+y4zvws5PzhpIuY4rrr4N/Ymk=";
    # Set this to the server IP and port.
    # IP of jakku.hostname
    # todo move it to secrets
    endpoint = "${secrets.jakku.ipv4}:51820"; # ToDo: route to endpoint not automatically configured https://wiki.archlinux.org/index.php/WireGuard#Loop_routing https://discourse.nixos.org/t/solved-minimal-firewall-setup-for-wireguard-client/7577

    # allowedIPs = [
    #   wgNetwork
    #   # "91.108.12.0/22"
    # ];
  };

  # map nixos configuration name
  # filter nixosConfigurations over tetos.wireguard ?
  # shoudl be generated from nixosConfigurations
  # TODO set ip ?
  clientPeers = [
    {
      # jedha
      id = 3;
      publicKey = "Zr5Q5e2cN6pscnok0z8d30numWMlzud9LE4n0KSSczE=";

    }
    {
      # tatooine
      id = 2;
      publicKey = "HPrWcZUuJMsxc+qDrN08IC9GJoy/c1UofmvmTC/bm3U=";

    }
    {
      # router
      id = 4;
      publicKey = "3dWxfxRgzHuxzKK5Ez+u/mVcxfONt51ndaaVjYk+e2Q=";
    }
    {
      # freebox
      id = 5;
      publicKey = "DbYbZFNLSxji4vfOS9Ep8u0ObIOVUR1R5SDOSzHOfwo";
    }
    {
      # smartphone
      id = 6;
      publicKey = "6LwkgvAZ9q4THWqqIeYg5MTpRfztgZ3HMgd4wcsXnA8=";
    }
  ];

  # TODO collect from nixosConfigurations. wireguard module
  # or rather collect from client peers
  # TODO expose then=m through
  # fqdn of each entry is "${name}.${zone}"; hickory-dns on neotokyo serves one zone per `zone`
  vpnHosts = [
    { name = "tatooine"; zone = "vpn"; ip = mkPeerIp 2; }
    { name = "jedha"; zone = "vpn"; ip = mkPeerIp 3; }
    { name = "home-assistant"; zone = "vpn"; ip = mkPeerIp 4; }
    { name = "jellyfin"; zone = "vps"; ip = mkPeerIp 1; }
    { name = "immich"; zone = "vps"; ip = mkPeerIp 1; }
    { name = "nextcloud"; zone = "vps"; ip = mkPeerIp 1; }
    { name = "telephone"; zone = "vps"; ip = mkPeerIp 6; }
  ];

  # /etc/hosts rendering of vpnHosts, for networking.extraHosts
  vpnHostsFile = concatStrings (map (h: "${h.ip} ${h.name}.${h.zone}\n") vpnHosts);

  inherit (builtins) concatStringsSep;
  concatStrings = concatStringsSep "";
  optionalString = cond: str: if cond then str else "";

  mkPeerIp = peerId: "10.100.0.${toString peerId}";

  # Placeholder substituted by bin/wg-quick-conf, so that private keys never reach the nix store
  privateKeyPlaceholder = "@WG_PRIVATE_KEY@";
in
{

  inherit clientPeers serverPeer;
  # for now
  inherit
    wgNetwork
    vpnHosts
    vpnHostsFile
    mkPeerIp
    privateKeyPlaceholder
    ;

  # Generates a wg-quick .conf (as accepted by the android/iOS apps) for a peer.
  # The private key is left as a placeholder, see bin/wg-quick-conf.
  # nix eval --raw .#lib.wireguard.mkWgQuickConf --apply 'f: f { id = 6; }'
  mkWgQuickConf =
    {
      id,
      # neotokyo (serverPeer) serves DNS over the tunnel
      dns ? if id == serverPeer.id then [ ] else [ (mkPeerIp serverPeer.id) ],
      endpoint ? serverPeer.endpoint,
    }:
    let
      mkPeerSection =
        p:
        ''

          [Peer]
          PublicKey = ${p.publicKey}
          AllowedIPs = ${if id == serverPeer.id then "${mkPeerIp p.id}/32" else wgNetwork}
          PersistentKeepalive = 25
        ''
        +
          optionalString (p ? endpoint)
            "Endpoint = ${if p.id == serverPeer.id then endpoint else p.endpoint}\n";
      peers = if id == serverPeer.id then clientPeers else [ serverPeer ];
    in
    ''
      [Interface]
      PrivateKey = ${privateKeyPlaceholder}
      Address = ${mkPeerIp id}/24
    ''
    + optionalString (dns != [ ]) "DNS = ${concatStringsSep ", " dns}\n"
    + concatStrings (map mkPeerSection peers);

  # load data from json
  mkWireguardPeer =
    {
      id,
      # the default on desktops, but not on router or jakku
      privateKeyFile,
      ...
    }:
    let
      mkPeer =
        p:
        (removeAttrs p [ "id" ])
        // {

          # Send keepalives every 25 seconds. Important to keep NAT tables alive.
          persistentKeepalive = 25;
          # used to generate routing table, if central node (id ==1) we have routes towards all other peers
          allowedIPs = if id == 1 then [ "${mkPeerIp p.id}/32" ] else [ wgNetwork ];
        };
    in

    {
      # Determines the IP address and subnet of the client's end of the tunnel interface.
      ips = [ "${mkPeerIp id}/24" ];
      listenPort = 51820; # to match firewall allowedUDPPorts (without this wg uses random port numbers)

      # Path to the private key file.
      #
      # Note: The private key can also be included inline via the privateKey option,
      # but this makes the private key world-readable; thus, using privateKeyFile is
      # recommended.
      inherit privateKeyFile;

      peers = if id == serverPeer.id then map mkPeer clientPeers else [ (mkPeer serverPeer) ];
    };
}
