{
  lib,
  # pkgs,
  secrets,
  # flakeSelf,
  # , secretsFolder
  config,
  withSecrets,
  ...
}:
let
  hickoryPort = config.services.hickory-dns.settings.listen_port;
in
{
  _imports = [
  ];

  # TODO fetch from secrets
  hostName = "neokoyo-no-secrets";
  domain = "domain-no-secrets";

  # if withSecrets then secrets.jakku.domain else "toto";

  useNetworkd = true;
  # useDHCP = true;

  # without these overrides, seems like nginx selects wrong server
  extraHosts = lib.wireguard.vpnHostsFile;

  firewall = {
    enable = true;
    allowedUDPPorts = [
      51820 # wireguard
      # nope
      # config.networking.wireguard.interfaces.wg0.listenPort
    ];

    allowedTCPPorts = [
      # This is just a test to see if I can access directly via wireguard
      5000
    ];

    # hickory only listens on the VPN address, so only open it on the wireguard interface
    interfaces.wg = lib.mkIf config.services.hickory-dns.enable {
      allowedUDPPorts = [ hickoryPort ];
      allowedTCPPorts = [ hickoryPort ];
    };
  };

  nat = {
    enable = true;
    enableIPv6 = true;
    externalInterface = "ens3";
    internalInterfaces = [ "wg" ];
  };

  # the interface itself (address, port, key) is created by tetos.wireguard (see ../default.nix);
  # as the server, neotokyo accepts every client peer
  wireguard.interfaces.wg.peers =
    (lib.mkWireguardPeer {
      inherit (config.tetos.wireguard) id privateKeyFile;
    }).peers;
}
# override hostname if secrets enabled
//
  lib.optionalAttrs
    (lib.debug.traceValFn (
      a: "neotokyo SECRETS ? ${toString a}. If yes overriding hostName"
    ) withSecrets)
    {
      inherit (secrets.jakku) hostName domain;

    }
