{
  flakeSelf,
  secrets,
  lib,
}:
let

  # old legacy one
  genNode =
    { name, ... }@attrs:
    let
      nixosCfg = flakeSelf.nixosConfigurations.${name};
    in
    genNodeFromConfig name nixosCfg;
  # {
  #   hostname = nixosCfg.config.networking.fqdnOrHostName;
  #
  #   # inherit (attrs) hostname;
  #   profiles.system = {
  #     # remoteBuild = false;
  #     user = "root";
  #     hostname = nixosCfg.config.networking.fqdnOrHostName; # attrs.hostname;
  #     # path = flakeSelf.inputs.deploy-rs.lib.${system}.activate.nixos nixosCfg;
  #     # path = flakeSelf.inputs.deploy-rs.lib.${system}.activate.nixos nixosCfg;
  #
  #   };
  # };

  genNodeFromConfig =
    name: nixosCfg:
    let
      system = nixosCfg.pkgs.stdenv.hostPlatform.system;
      isIxeal = builtins.traceVerbose "deploy-rs: checking name ${name}" lib.hasPrefix "ixeal" name;
      # hostname: hostname == "wsl";
    in
    {
      hostname = nixosCfg.config.networking.fqdnOrHostName;

      # inherit (attrs) hostname;
      profiles.system = {
        # remoteBuild = false;
        user = "root";
        hostname = nixosCfg.config.networking.fqdnOrHostName; # attrs.hostname;
        path = flakeSelf.inputs.deploy-rs.lib.${system}.activate.nixos nixosCfg;

      };
    }
    // lib.optionalAttrs isIxeal {
      # -A => Enables forwarding of connections from an authentication agent such as ssh-agent(1).
      sshOpts = [ "-A" ];
      remoteBuild = true;
      interactiveSudo = false;
    };

  hostsConfigs = lib.flip lib.mapAttrs (lib.filterAttrs (
    name: val:
    builtins.trace "deploy-rs target node : ${name} has secrets ? ${toString val.config.tetos.withSecrets}" val.config.tetos.withSecrets
  ) flakeSelf.nixosConfigurations) genNodeFromConfig;

in
{
  # This is the user that the profile will be deployed to (will use sudo if not the same as above).
  # If `sshUser` is specified, this will be the default (though it will _not_ default to your own username)
  sshUser = "teto";
  # user = "root";

  # Which sudo command to use. Must accept at least two arguments:
  # the user name to execute commands as and the rest is the command to execute
  # This will default to "sudo -u" if not specified anywhere.
  # sudo = "doas -u";

  # and override per-node
  interactiveSudo = true;

  # This is an optional list of arguments that will be passed to SSH.
  # sshOpts = [ "-p" "2121" ];

  # Fast connection to the node. If this is true, copy the whole closure instead of letting the node substitute.
  # This defaults to `false`
  fastConnection = false;

  # If the previous profile should be re-activated if activation fails.
  # This defaults to `true`
  autoRollback = true;

  # See the earlier section about Magic Rollback for more information.
  # This defaults to `true`
  magicRollback = true;

  # The path which deploy-rs will use for temporary files, this is currently only used by `magicRollback` to create an inotify watcher in for confirmations
  # If not specified, this will default to `/tmp`
  # (if `magicRollback` is in use, this _must_ be writable by `user`)
  # tempPath = "/home/someuser/.deploy-rs";

  # Build the derivation on the target system.
  # Will also fetch all external dependencies from the target system's substituters.
  # This default to `false`
  # depends
  remoteBuild = false;

  # Timeout for profile activation.
  # This defaults to 240 seconds.
  activationTimeout = 600;

  # Timeout for profile activation confirmation.
  # This defaults to 30 seconds.
  confirmTimeout = 60;

  # for now
  # sshOpts = [ "-F" "ssh_config" ];
  # TODO go through all nixosConfigurations actually ?
  # If you require a signing key to push closures to your server, specify the path to it in the LOCAL_KEY environment variable.
  nodes =
    let
    in
    hostsConfigs
    // {
      # Keep the deploy-rs node name aligned with the configured machine hostname.
      # passer une config  --cores 2 --max-jobs 1 --cores 4
      "dev-ia" = hostsConfigs.ixeal-spark;

      neptune-no-secrets =
        genNode {
          name = "neptune";
          hostname = "neptune";
        }
        // {
          # while working around require-sigs issue
          # remoteBuild = true;

          sshOpts = [
            # "-p12666"
            #NIXOS_NO_CHECK=1
            # "-oSendEnv=NIXOS_NO_CHECK"
            # "-p22"
            # "-F" "ssh_config"
            # "-i/home/teto/.ssh/id_rsa"
            # "-p${toString secrets.router.sshPort}"
          ];
          user = "root";
          sshUser = "teto";
        };

      router = genNode {
        name = "router";
        # local-facing address
        hostname = "router";
      };

      #
      jedha =
        genNode {
          name = "jedha";
          # fetch from secrets
          hostname = secrets.jedha.hostname;
        }
        // {
          # interactiveSudo = true;
          sshUser = "teto";
        };

      neotokyo =
        genNode {
          name = "neotokyo";
        }
        // {
          sshUser = "teto";
        };
    };
}
#         {
# }
