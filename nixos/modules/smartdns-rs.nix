/*
  Minimal module for smartdns-rs (https://github.com/mokeyish/smartdns-rs),
  the Rust rewrite of SmartDNS. Package lives in by-name/sm/smartdns-rs.

  Upstream nixpkgs' services.smartdns hardcodes the C package and its unit,
  hence this separate module.
*/
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.smartdns-rs;

  # Same rendering as nixpkgs' services.smartdns: "key value" lines,
  # lists become repeated keys, booleans become yes/no.
  confFile = pkgs.writeText "smartdns-rs.conf" (
    lib.generators.toKeyValue {
      mkKeyValue = lib.generators.mkKeyValueDefault {
        mkValueString =
          v: if lib.isBool v then lib.boolToYesNo v else lib.generators.mkValueStringDefault { } v;
      } " ";
      listsAsDuplicateKeys = true;
    } cfg.settings
  );
in
{
  options.services.smartdns-rs = {
    enable = lib.mkEnableOption "smartdns-rs, a local DNS server picking the fastest IP";

    package = lib.mkPackageOption pkgs "smartdns-rs" { };

    settings = lib.mkOption {
      type =
        let
          atom = lib.types.oneOf [
            lib.types.str
            lib.types.int
            lib.types.bool
          ];
        in
        lib.types.attrsOf (lib.types.coercedTo atom lib.toList (lib.types.listOf atom));
      default = { };
      example = lib.literalExpression ''
        {
          bind = "127.0.0.1:6053";
          server-https = "https://1.1.1.1/dns-query";
          server-tls = [ "9.9.9.9" "1.1.1.1" ];
          speed-check-mode = "ping,tcp:443";
          prefetch-domain = true;
        }
      '';
      description = ''
        smartdns-rs configuration, rendered as `key value` lines (lists repeat the key).
        See <https://pymumu.github.io/smartdns/en/config/basic-config/>.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    services.smartdns-rs.settings = {
      # Log to stdout so it ends up in the journal; log-num 0 disables the file
      # logger, which otherwise writes to /var/log/smartdns/smartdns.log
      log-console = lib.mkDefault true;
      log-num = lib.mkDefault 0;
      log-level = lib.mkDefault "info";
      # Without an explicit path, the cache would land in $TMPDIR (PrivateTmp)
      cache-file = lib.mkDefault "/var/cache/smartdns-rs/smartdns.cache";
    };

    systemd.services.smartdns-rs = {
      description = "smartdns-rs DNS server";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      before = [ "nss-lookup.target" ];
      restartTriggers = [ confFile ];

      serviceConfig = {
        ExecStart = "${lib.getExe cfg.package} run -c ${confFile}";
        Restart = "on-failure";

        DynamicUser = true;
        CacheDirectory = "smartdns-rs";
        StateDirectory = "smartdns-rs";

        # Port 53 binding and ICMP ping for speed-check-mode.
        # nftset/ipset rules would also need CAP_NET_ADMIN.
        AmbientCapabilities = [
          "CAP_NET_BIND_SERVICE"
          "CAP_NET_RAW"
        ];
        CapabilityBoundingSet = [
          "CAP_NET_BIND_SERVICE"
          "CAP_NET_RAW"
        ];

        NoNewPrivileges = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateTmp = true;
        PrivateDevices = true;
        ProtectKernelTunables = true;
        ProtectKernelModules = true;
        ProtectControlGroups = true;
        RestrictAddressFamilies = [
          "AF_INET"
          "AF_INET6"
          "AF_UNIX"
          "AF_NETLINK"
        ];
        RestrictNamespaces = true;
        LockPersonality = true;
        MemoryDenyWriteExecute = true;
        SystemCallArchitectures = "native";
      };
    };
  };
}
