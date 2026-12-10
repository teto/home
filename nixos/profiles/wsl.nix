{ pkgs, config, ... }:
{

  /*
    remove the warnings:
      systemd-user-runtime-dir[896]: Failed to remove runtime directory /run/user/1000 (after unmounting): Operation not permitted
    systemd-user-runtime-dir[896]: Attempted to remove disk file system under "/run/user/1000", and we can't allow that.
  */
  users.users.teto.linger = true;

  # TODO upstream to nixos-wsl ?
  # Point the path WSL init reads at the Nix tzdata package
  systemd.tmpfiles.rules = [
    "L+ /usr/share/zoneinfo - - - - ${pkgs.tzdata}/share/zoneinfo"
  ];

  environment.sessionVariables = {
    LD_LIBRARY_PATH = [ "/usr/lib/wsl/lib" ];
  };



  wsl = {
    enable = true;

    # to avoid warnings when windows attempts to shut down wsl 
    # see https://github.com/nix-community/NixOS-WSL/issues/1149#issuec
    extraBin = [ { src = "${config.systemd.package}/bin/systemctl"; } ];
    defaultUser = "teto";
    startMenuLaunchers = true;
    useWindowsDriver = true; # else "mkWslLib" use would complain
    wslConf = {
      # network.hostname = "hal";
      # gpu = {
      #   enabled = true;
      #   appendLibPath = true;
      # };
      boot = {
        # Set a command to run when a new WSL instance launches. This example starts the Docker container service.
        # bash echo "hello " ?
        # command="service docker start";
      };

    };
  };

}
