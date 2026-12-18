{
  flakeSelf,
  lib,
  # pkgs,
  withSecrets,
  # secrets,
  ...
}:
let
  # only do it for builders like jedha / jakku ? get hostname as key ?
  # aka do they have harmonia enabled ?
  hostsConfigs =
    let
      # predicate that decides whether we want the nix-daemon to access that host
      enable =
        _: nixosCfg:

        nixosCfg.config.services.harmonia.cache.enable
        || nixosCfg.config.services.harmonia.cache.enable
        || nixosCfg.config.tetos.remoteBuilder;

    in
    lib.mapAttrs
      (
        _: nixosCfg:
        flakeSelf.tetosLib.genSshClientConfig nixosCfg
        // {
          User = "teto";
        }
      )
      (
        lib.filterAttrs (

          enable
        ) flakeSelf.nixosConfigurations
      );
in

{
  imports = [
    # flakeSelf.homeModules.neovim
  ];

  home.stateVersion = "26.05";

  # to generate ssh config file for the nix builder
  programs.ssh = {
    enable = withSecrets;
    enableDefaultConfig = false;
    # todo add publickey for my server

    settings = hostsConfigs;

    # KnownHostsCommand
    # GlobalKnownHostfiles Specifies one or more files to use for the global host key database, separated by whitespace. The default is /etc/ssh/ssh_known_hosts, /etc/ssh/ssh_known_hosts2.
    extraOptionOverrides = lib.optionalAttrs withSecrets {
      # TODO i might as well have saved the whole ssh-keyscan ?!
      # GlobalKnownHostfiles = pkgs.writeText "global_known_host_files" ''
      #   '';
    };

  };

}
