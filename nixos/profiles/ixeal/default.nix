{ pkgs, flakeSelf, secrets, ... }:
{

  imports = [
    # flakeSelf.nixosProfiles.docling-serve
    flakeSelf.nixosProfiles.mysql
  ];
  home-manager.users.teto = {
    imports = [
      ../../wsl/hm-teto.nix
    ];
    # ~/.my.cnf
    # we have to disable ssl checking because the certificate concerns another host
    # home.file.".my.cnf".text = ''
    # [client-preprod]
    # host=srv-intranet-t.ixeal.local
    # user=nutrixeal
    # disable-ssl-verify-server-cert
    # '';
  };

  environment.systemPackages = [
    pkgs.mariadb-ai-plugins
    /*
      # Reinstall the tooling: removal runs first, so this is the idiom rather than a conflict
      mariadb-shell -- mcp setup --removeMigrator --installMigrator

      # Machine-readable state
      mariadb-shell -- mcp setup --show --json
    */
    pkgs.mariadb-shell

    pkgs.heidisql

    pkgs.mcp-hub
    # to get autocompletion https://wiki.nixos.org/wiki/Mysql ?
    # pkgs.mycli #  - pycryptodomex~=3.23.0 not satisfied by version 3.24.1
  ];

  # root CA "CN=ixeal": PEM kept in git-crypted secrets.nix to keep it out of the public repo
  security.pki.certificates = [ secrets.ixeal.caCert ];

  # temporary hack
  # networking.extraHosts = ''
  #   192.168.6.184 p7
  #   '';
  #
  # declarative config of mariadb-shell MCP
  # what are those paths ?
  # ~/.mariadb-shell/plugin_data/mcp_plugin/settings.json
  # {
  #     "allowedPaths": [
  #         "/home/teto/Nextcloud/ixeal",
  #         "/home/teto/ixeal/ia"
  #     ]
  # }⏎

}
