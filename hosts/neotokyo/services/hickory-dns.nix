/*
  small reminder about syntax

  - "@" is the zone’s root
  - "IN" means "INTERNET"

  dns server serving hosts inside the VPN
*/
{
  pkgs,
  secrets,
  config,
  lib,
  ...
}:
let 
  # 10.100.0.1
  jakkuIp = lib.wireguard.mkPeerIp lib.wireguard.serverPeer.id;

  # One authoritative zone per `zone` used in lib.wireguard.vpnHosts (e.g. "vpn", "vps")
  vpnZones = lib.mapAttrsToList (zone: records: {
    inherit zone;
    zone_type = "Primary";
    file = pkgs.writeText "${zone}.zone" ''
      $ORIGIN ${zone}.
      $TTL 300
      @ IN SOA ns.${zone}. hostmaster.${zone}. (1 3600 600 86400 300)
      @ IN NS ns.${zone}.
      ns IN A ${jakkuIp}
      ${lib.concatMapStringsSep "\n" (h: "${h.name} IN A ${h.ip}") records}
    '';
  }) (lib.groupBy (h: h.zone) lib.wireguard.vpnHosts);
in
{
  enable = true;

  # TODO pass extraFlags like zonedir to systemd service
  validateConfig = true;

  settings = {
    # Only reachable from the wireguard VPN; this also keeps clear of
    # systemd-resolved's 127.0.0.53 stub.
    # wg0 must be up before hickory starts, see systemd.services.hickory-dns in ../default.nix
    listen_addrs_ipv4 = [ jakkuIp ];
    listen_addrs_ipv6 = [ ];
    # we cant change it (at least easily on android)
    listen_port = 53;

    # With only an allow list, every other client is refused
    # allow_networks = [
    #   "127.0.0.0/8"
    #   "192.168.1.0/24"
    # ];

    # Exact-name zones avoid taking authority over unrelated .home names.
    # zones are freeform
    ## The zone origin; a trailing '.' is implied.
    # https://hickory-dns.org/config/#running-the-server
    # A forwarder is an External zone with a forward store. Use zone = "." to forward every query, or a narrower name to forward only that part of the tree.

    # [[zones.stores]]
    # type = "recursor"
    # roots = "default/root.zone"


    #     invalid blocklist entry ' '; skipping entry
    # 2026-12-28 01:53 hickory-dns[740]: 2026-12-28T01:53:02.342360Z  WARN hickory_server::store::blocklist: invalid blocklist entry 'ff02::3 ip6-allhosts'; skipping
    zones = [

      # use stevenblack-blocklist
      # blocklist est au format de
      {
        zone = ".";
        zone_type = "External";
        stores = [
          {
            type = "blocklist";
            lists = [
              "${pkgs.stevenblack-blocklist}/hosts"
            ];
            wildcard_match = true;
            min_wildcard_depth = 2;
            sinkhole_ipv4 = "0.0.0.0";
            # sinkhole_ipv6 = "::ffff:c0:0:2:1";
            block_message = "This query has been blocked by the DNS server";
            log_clients = false;
          }

          {

            type = "forward";
            # Use the router directly, never /etc/resolv.conf (which points here).
            name_servers = [
              {
                # use gandi NS server ?
                ip = "217.70.177.39";
                trust_negative_responses = true;
                connections = [
                  { protocol.type = "udp"; }
                  { protocol.type = "tcp"; }
                ];
              }
            ];
          }
        ];
      }

      (
        let
          fqdn = config.networking.fqdn;
        in
        {
          zone = fqdn;
          zone_type = "Primary";
          # Source of Authority is mandatory ?
          # @ IN SOA ns.${name}. hostmaster.${name}. (1 3600 600 86400 300)
          # ; Définition du TTL par défaut (en secondes) et de l'origine
          # $TTL 86400
          # $ORIGIN example.com.
          #
          # ; Enregistrement SOA (Start of Authority) - Début d'autorité
          # @   IN  SOA ns1.example.com. admin.example.com. (
          #         2026092601 ; Numéro de série (AAAAJJMMPP)
          #         3600       ; Rafraîchissement (Refresh)
          #         1800       ; Nouvelle tentative (Retry)
          #         604800     ; Expiration (Expire)
          #         86400 )    ; TTL négatif minimum (Minimum TTL)
          file =
            let

              # use @ to refer to current thanks to $ORIGIN
              # TODO add only private addresses )jellyfin

              # TODO restore them on gandi
                  # blog           CNAME   ${name}.
                  # www            CNAME   ${name}.
                  # nixbot         CNAME   ${name}.
                  # status         CNAME   ${name}.
                  # cache          CNAME   ${name}.
              genZone =
                name:
                pkgs.writeText "${name}.zone" ''
                  $ORIGIN ${name}.
                  $TTL 300
                  @ IN SOA ns.${name}. hostmaster.${name}. (1 3600 600 86400 300)
                  @ IN NS ns.${name}.
                  @  IN A ${secrets.jakku.ipv4}


                  immich         A       ${jakkuIp}

                '';
              # @               SRV     .

              #                   ; _Service._Proto.Name TTL Class SRV Priority Weight Port Target
              # server          SRV     1 1 443 alias

              # @ IN CNAME piper.jedha.home. jedha.home.
              # @ IN CNAME faster-whisper.jedha.home. jedha.home.

            in
              # not a 
              genZone fqdn;
        }
      )
    ]
    ++ vpnZones;
  };
}
