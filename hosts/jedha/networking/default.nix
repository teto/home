{
  lib,
  withSecrets,
  secretsFolder,
  ...
}:
{
  hostName = "jedha";
  domain = "home"; # ".local"; # Define your hostname.

  wireless = {
    scanOnLowSignal = false; # consume less energy and we dont roam anyway
  };

  networkmanager = {
    enable = true;

    unmanaged = [
      # we prefer to configure it with networkd
      "interface-name:enp11s0"
      #   "interface-name:r?-*"
      "interface-name:wlan1" # to avoid putting mac
      # wg0 is created by systemd-networkd (networking.wireguard); if NM manages it,
      # "disconnecting" it in the applet flushes its IPs and NM has no profile to bring it back
      "interface-name:wg0"
    ];
    wifi = {
      backend = "iwd";
      # accept null/false/true
      # with `powersave` enabled, the link gets into DORMANT mode and then it becomes impossible to wake it up
      powersave = false;
    };

    # NetworkManager counterpart of services.openvpn.servers.ixeal
    # (nixos/profiles/ixeal/openvpn.nix), translated from ../../../nixos/profiles/ixeal/client.ovpn
    # so it can be toggled from the applet / nmcli: `nmcli connection up ixeal`.
    ensureProfiles = lib.mkIf withSecrets {
      # must define IXEAL_VPN_USERNAME=...; values are substituted by envsubst at
      # activation time, so the username never lands in the nix store
      environmentFiles = [ "${secretsFolder}/ixeal-vpn.env" ];

      # problem is network-manager doesn't respect "pull-filter", it filters keys
      # profiles.ixeal =
      #   let
      #     certDir = "/home/teto/Nextcloud/ixeal/Mobile VPN";
      #   in
      #   {
      #     connection = {
      #       id = "ixeal";
      #       type = "vpn";
      #       autoconnect = false;
      #       # only teto may see/activate it
      #       permissions = "user:teto;";
      #     };
      #     vpn = {
      #       service-type = "org.freedesktop.NetworkManager.openvpn";
      #       connection-type = "password-tls"; # cert + key + auth-user-pass
      #       username = "$IXEAL_VPN_USERNAME";
      #       # 1 = agent-owned: the applet / nmcli asks for the password and may store it in the keyring
      #       password-flags = "1";
      #
      #       remote = "90.18.158.134:443";
      #       dev = "tun";
      #       proto-tcp = "no";
      #       ca = "${certDir}/ca.crt";
      #       cert = "${certDir}/client.crt";
      #       key = "${certDir}/client.pem";
      #       verify-x509-name = "subject:O=WatchGuard_Technologies, OU=Fireware, CN=Fireware SSLVPN Server";
      #       # remote-cert-eku "TLS Web Server Authentication"
      #       remote-cert-tls = "server";
      #       tls-version-min = "1.2";
      #       cipher = "AES-256-GCM";
      #       data-ciphers = "AES-256-GCM";
      #       auth = "SHA256";
      #       float = "yes";
      #       reneg-seconds = "28800";
      #       # keepalive 10 60
      #       ping = "10";
      #       ping-restart = "60";
      #     };
      #     ipv4 = {
      #       method = "auto";
      #       # only route the VPN's subnets through the tunnel
      #       never-default = true;
      #       # NM has no pull-filter: `pull-filter ignore "route 192.168.1.0"` from the
      #       # openvpn service has no direct equivalent. If the pushed 192.168.1.0/24 route
      #       # clashes with the LAN, uncomment and list the wanted routes explicitly:
      #       # ignore-auto-routes = true;
      #       # route1 = "192.168.6.0/24";
      #     };
      #     ipv6.method = "ignore";
      #   };
    };
  };

  hosts = {
    # hickory-dns can't query separately jedha.home as it's the zone for my services
    # coredns apparently can
    # maybe I could have resolved
    "192.168.1.83" = [ "jedha.home" ];
    # a test, better would be to have nginx recognize another thing
    "10.100.0.1" = [ "neotokyo.local" ];
  };

  resolvconf = {
    # Whether DNS configuration is managed by resolvconf.
    enable = false;
    # creates problem with buffalo check if it blocks requests or what
    # it is necessary to use dnssec though :(
    dnsExtensionMechanism = false;
    dnsSingleRequest = false;
    # useLocalResolver = true; ?
  };

  useNetworkd = true;

  # coupled with useNetworkd, it creates a .network entry for each  interface,
  # which can conflict with systemd.network
  interfaces.enp11s0 = {
    #wakeOnLan.policy
    wakeOnLan.enable = true;
    useDHCP = true;
  };

  # to allow wireshark to capture from netlink
  # networking.localCommands = ''
  #   ip link show nlmon0
  #   if [ $? -ne 0 ]; then
  #     ip link add nlmon0 type nlmon
  #     ip link set dev nlmon0 up
  #   fi
  # '';

  # mostly to add blocklsit
  # hostFiles
}
