# Runs the MariaDB MCP server shipped with mariadb-shell over Streamable HTTP.
#
# The server reads its configuration (multi-tenant mode, users, API keys,
# connections) from the mariadb-shell user config dir, which this module puts in
# `stateDir`. That configuration holds secrets, so it is managed imperatively with
# the `mariadb-mcp-setup` wrapper, which runs `mariadb-shell -- mcp setup` as the
# service user, e.g.:
#
#   sudo mariadb-mcp-setup --multiTenant=true
#   sudo mariadb-mcp-setup --addUser=open-webui --name="Open WebUI"
#   sudo mariadb-mcp-setup --user=open-webui --addConnection=user@localhost:3306
#   sudo mariadb-mcp-setup --show --allUsers=true
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.mariadb-mcp;

  # mariadb-shell has no option to extend the instructions its MCP server sends to
  # clients at initialize, so append ours to the built-in ones.
  package =
    if lib.trim cfg.instructions == "" then
      cfg.package
    else
      cfg.package.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace lib/mariadb-shell/plugins/mcp_plugin/lib/server.py \
            --replace-fail '            *rules,' '            *rules,
                      open("${pkgs.writeText "mariadb-mcp-instructions" cfg.instructions}", encoding="utf-8").read(),'
        '';
      });

  environment = {
    HOME = cfg.stateDir;
    MARIADB_SHELL_USER_CONFIG_HOME = cfg.stateDir;
  };

  setupWrapper = pkgs.writeShellScriptBin "mariadb-mcp-setup" ''
    exec ${lib.getExe' pkgs.util-linux "runuser"} -u ${cfg.user} -- \
      ${lib.getExe' pkgs.coreutils "env"} ${
        lib.concatStringsSep " " (lib.mapAttrsToList (n: v: "${n}=${v}") environment)
      } \
      ${lib.getExe package} -- mcp setup "$@"
  '';

  # Refuses to start the server when `checkUser` has no API key, i.e. when the
  # imperative setup (see top of file) was not done. The key is captured, not
  # printed, so it does not end up in the journal.
  checkScript = pkgs.writeShellScript "mariadb-mcp-check" ''
    set -u
    if ! key=$(${lib.getExe package} -- mcp setup --showApiKey ${lib.escapeShellArg cfg.checkUser} 2>&1); then
      echo "mariadb-mcp: no API key for user '${cfg.checkUser}', configure it with mariadb-mcp-setup" >&2
      exit 1
    fi
    if [ -z "$key" ]; then
      echo "mariadb-mcp: empty API key for user '${cfg.checkUser}', configure it with mariadb-mcp-setup" >&2
      exit 1
    fi
  '';
in
{
  options.services.mariadb-mcp = {
    enable = lib.mkEnableOption "the MariaDB MCP server from mariadb-shell";

    package = lib.mkPackageOption pkgs "mariadb-shell" { };

    host = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Address the MCP server binds to.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 8084;
      description = ''
        TCP port the MCP server listens on. The endpoint is
        `http://<host>:<port>/mcp`. mariadb-shell defaults to 8080, which
        clashes with open-webui, hence a different default here.
      '';
    };

    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Open `port` in the firewall.";
    };

    extraArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [
        "--maxConnections=16"
        "--publicUrl=http://mcp.p7.ixeal.local/mcp"
      ];
      description = "Extra arguments for `mariadb-shell -- mcp start-server`.";
    };

    instructions = lib.mkOption {
      type = lib.types.lines;
      default = "";
      example = "Amounts are stored in cents.";
      description = ''
        Text appended to the instructions the MCP server sends to its clients.
        Clients such as open-webui add them to the system prompt, only when the
        server is enabled in the conversation. Ends up in the Nix store.
      '';
    };

    checkUser = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = "open-webui";
      description = ''
        MCP user whose API key must exist before the server starts (checked with
        `mcp setup --showApiKey`). Set to null to skip the check.
      '';
    };

    user = lib.mkOption {
      type = lib.types.str;
      default = "mariadb-mcp";
      description = "User the server runs as.";
    };

    group = lib.mkOption {
      type = lib.types.str;
      default = "mariadb-mcp";
      description = "Group the server runs as.";
    };

    stateDir = lib.mkOption {
      type = lib.types.path;
      default = "/var/lib/mariadb-mcp";
      description = "Directory holding the mariadb-shell configuration of the server.";
    };
  };

  config = lib.mkIf cfg.enable {
    users.users.${cfg.user} = {
      isSystemUser = true;
      group = cfg.group;
      home = cfg.stateDir;
    };
    users.groups.${cfg.group} = { };

    systemd.tmpfiles.settings."10-mariadb-mcp".${cfg.stateDir}.d = {
      inherit (cfg) user group;
      mode = "0700";
    };

    environment.systemPackages = [ setupWrapper ];

    systemd.services.mariadb-mcp = {
      description = "MariaDB MCP server (mariadb-shell)";
      wantedBy = [ "multi-user.target" ];
      after = [
        "network-online.target"
        "mysql.service"
      ];
      wants = [ "network-online.target" ];
      inherit environment;

      serviceConfig = {
        ExecStartPre = lib.mkIf (cfg.checkUser != null) checkScript;
        # Add --show --allUsers=true
        ExecStart = lib.escapeShellArgs (
          [
            (lib.getExe package)
            "--"
            "mcp"
            "start-server"
            "--transport=streamable-http"
            "--host=${cfg.host}"
            "--port=${toString cfg.port}"
          ]
          ++ cfg.extraArgs
        );
        User = cfg.user;
        Group = cfg.group;
        WorkingDirectory = cfg.stateDir;
        Restart = "on-failure";
        RestartSec = 5;

        # hardening
        NoNewPrivileges = true;
        PrivateTmp = true;
        PrivateDevices = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        ReadWritePaths = [ cfg.stateDir ];
        ProtectKernelTunables = true;
        ProtectKernelModules = true;
        ProtectControlGroups = true;
        RestrictSUIDSGID = true;
        LockPersonality = true;
        RestrictAddressFamilies = [
          "AF_INET"
          "AF_INET6"
          "AF_UNIX"
        ];
      };
    };

    networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ cfg.port ];
  };
}
