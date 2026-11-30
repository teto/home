{ pkgs, flakeSelf, ... }:
{

  imports = [
    # flakeSelf.nixosProfiles.docling-serve
    flakeSelf.nixosProfiles.mysql
  ];

  environment.systemPackages = [
    pkgs.mariadb-ai-plugins
    /*
    # Reinstall the tooling: removal runs first, so this is the idiom rather than a conflict
    mariadb-shell -- mcp setup --removeMigrator --installMigrator

    # Machine-readable state
    mariadb-shell -- mcp setup --show --json
    */
    pkgs.mariadb-shell

    pkgs.mcp-hub
    # to get autocompletion https://wiki.nixos.org/wiki/Mysql ?
    # pkgs.mycli #  - pycryptodomex~=3.23.0 not satisfied by version 3.24.1
  ];

  # temporary hack
  networking.extraHosts = ''
    192.168.6.184 p7
    '';



}
