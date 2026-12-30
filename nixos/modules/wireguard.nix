# move to "tetos" subfolder?
{
  config,
  lib,
  pkgs,
  secrets,
  # withSecrets,
  ...
}:
let
  cfg = config.tetos.wireguard;

  # hack around
  wgLib = import ../../tetos/lib/wireguard.nix {
    inherit secrets;
  };
  inherit (wgLib) mkPeerIp wgNetwork;

  hasDns = cfg.dns.servers != [ ] || cfg.dns.domains != [ ];
  inherit (config.networking.wireguard) useNetworkd;
in
{
  options = {
    tetos.wireguard = {
      enable = lib.mkEnableOption "wireguard";

      id = lib.mkOption {
        # default = false;
        # apply :
        type = lib.types.int;
        description = ''
          Number used to generate IP
        '';
      };

      publicKey = lib.mkOption {
        # default = false;
        type = lib.types.str;
        description = ''
          pubkey
        '';
      };

      privateKeyFile = lib.mkOption {
        type = lib.types.str;
        description = ''
          path towards file containing private peer key file
        '';
      };

      dns = {
        servers = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          example = [ "10.100.0.1" ];
          description = ''
            DNS servers set on the wireguard link (via systemd-resolved) while it is up.
          '';
        };

        domains = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          example = [ "~vpn" ];
          description = ''
            Domains set on the wireguard link. Prefix with "~" for routing-only
            domains (queries for them go to `servers`, but they are not used as search domains).
          '';
        };
      };

      # a list of nixosConfigurations ?
      peers = lib.mkOption {
        # NixOS configuration values are module fixpoints.  Treat them as
        # opaque values instead of recursively traversing their attributes.
        type = lib.types.listOf lib.types.raw;
        default = [ ];
        description = ''
          list of nixos configurations that we should connect with
        '';
      };
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = hasDns -> config.services.resolved.enable;
        message = "tetos.wireguard.dns requires services.resolved.enable";
      }
    ];

    # networkd backend: the module generates the "40-wg" .network unit, add DNS to it
    systemd.network.networks."40-wg" = lib.mkIf (hasDns && useNetworkd) {
      dns = cfg.dns.servers;
      domains = cfg.dns.domains;
    };

    networking.wireguard.interfaces.wg = {
      # scripted backend: set the link DNS once the interface is up
      # (resolved forgets it on its own when the link disappears)
      postSetup = lib.mkIf (hasDns && !useNetworkd) ''
        ${lib.optionalString (cfg.dns.servers != [ ]) "${pkgs.systemd}/bin/resolvectl dns wg ${lib.escapeShellArgs cfg.dns.servers}"}
        ${lib.optionalString (cfg.dns.domains != [ ]) "${pkgs.systemd}/bin/resolvectl domain wg ${lib.escapeShellArgs cfg.dns.domains}"}
      '';

      # "wg" is the network interface name, the same on every host.
      # we shall get rid of mkWireguardPeer
      # wg0 = lib.mkWireguardPeer {
      #   inherit (cfg) id publicKey privateKeyFile;
      # };
      # Determines the IP address and subnet of the client's end of the tunnel interface.
      ips = [ "${mkPeerIp cfg.id}/24" ];
      listenPort = 51820; # to match firewall allowedUDPPorts (without this wg uses random port numbers)

      # Path to the private key file.
      #
      # Note: The private key can also be included inline via the privateKey option,
      # but this makes the private key world-readable; thus, using privateKeyFile is
      # recommended.
      inherit (cfg) privateKeyFile;

      # map over peers
      # peers = if id == serverPeer.id then map mkPeer clientPeers else [ (mkPeer serverPeer) ];
      peers = lib.flip map cfg.peers (
        peer:
        let
          p = builtins.trace "Looking at ${peer.config.networking.hostName}" peer.config.tetos.wireguard;
        in
        {
          # lib.mkPeer {

          inherit (p) publicKey;

          persistentKeepalive = 25;
          # used to generate routing table, if central node (id ==1) we have routes towards all other peers
          # could be done depending on number of peer ?
          allowedIPs = if cfg.id == 1 then [ "${mkPeerIp p.id}/32" ] else [ wgNetwork ];

        }
        // lib.optionalAttrs (cfg.id != 1) {
          endpoint = "${secrets.jakku.ipv4}:51820"; # ToDo: route to endpoint not automatically configured https://wiki.archlinux.org/index.php/WireGuard#Loop_routing https://discourse.nixos.org/t/solved-minimal-firewall-setup-for-wireguard-client/7577

        }
      );

    };

    # firewall.allowedUDPPorts = [
    #   51820 # wireguard
    # ];
    # networking.firewall = {
    #   allowedUDPPorts = [ 51820 ]; # Clients and peers can use the same port, see listenport
    # };

    # boot.extraModulePackages = with config.boot.kernelPackages; [ wireguard ];
    environment.systemPackages = [ pkgs.wireguard-tools ];

    # add wireguard peers
    # TODO remove count on remote server
    # networking.extraHosts = lib.wireguard.vpnHostsFile;

  };
}
