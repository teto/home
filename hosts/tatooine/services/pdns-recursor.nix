/*
  Local PowerDNS Recursor: replaces systemd-resolved (and adguardhome) on tatooine.

  It resolves iteratively from the root servers, so it does not depend on the
  DNS server handed out by DHCP; home names are forwarded to the LAN.
  /etc/resolv.conf points to 127.0.0.1 (networking.resolvconf.useLocalResolver,
  set by the module).

  Check:  rec_control --socket-dir=/run/pdns-recursor get-all
          dig @127.0.0.1 jedha.home
*/
{ pkgs, ... }:
let
  routerIp = "192.168.1.11";
  freeboxIp = "192.168.1.254";
  ixealDns = "192.168.6.60";

  # Turn the stevenblack hosts file into an RPZ zone: blocked names get NXDOMAIN.
  blocklistRpz = pkgs.runCommand "stevenblack.rpz" { } ''
    {
      echo '$TTL 300'
      echo '@ SOA localhost. hostmaster.localhost. 1 3600 600 86400 300'
      echo '@ NS localhost.'
      awk '$1 == "0.0.0.0" && $2 != "0.0.0.0" && $2 ~ /\./ { print $2 " CNAME ."; print "*." $2 " CNAME ." }' \
        ${pkgs.stevenblack-blocklist}/hosts
    } > $out
  '';
in
{
  # dont
  enable = false;

  # only serve this machine
  dns.address = [
    "127.0.0.1"
    "::1"
  ];
  dns.allowFrom = [
    "127.0.0.0/8"
    "::1/128"
  ];

  # serve names from /etc/hosts (networking.hosts)
  exportHosts = true;

  # authoritative: the router's hickory-dns serves the jedha.home zone
  forwardZones = {
    "jedha.home" = "${routerIp}:153";
  };

  # recursive: the freebox knows the LAN's .home names
  forwardZonesRecurse = {
    "home" = freeboxIp;
    # DNS pushed by the ixeal VPN: only reachable while openvpn-ixeal is up.
    # The search domains are added by the VPN's up script (nixos/profiles/ixeal/openvpn.nix).
    "ixeal.local" = ixealDns;
  };

  settings = {
    # .home and .local are not real TLDs: the root proves they do not exist, so validation
    # would mark the forwarded answers as bogus.
    dnssec.negative_trustanchors = [
      {
        name = "home";
        reason = "private LAN zone";
      }
      {
        name = "local";
        reason = "ixeal VPN zone (ixeal.local)";
      }
    ];

    recursor.rpzs = [
      {
        name = "${blocklistRpz}";
        policyName = "stevenblack";
      }
    ];
  };
}
