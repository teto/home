{
  pkgs,
  flakeSelf,
  secrets,
  ...
}:
{

  imports = [
    # flakeSelf.nixosProfiles.docling-serve
    flakeSelf.nixosProfiles.mysql
    ./openvpn.nix
  ];
  home-manager.users.teto = {
    # ~/.my.cnf
    # we have to disable ssl checking because the certificate concerns another host
    # home.file.".my.cnf".text = ''
    # [client-preprod]
    # host=srv-intranet-t.ixeal.local
    # user=nutrixeal
    # disable-ssl-verify-server-cert
    # '';
  };

  # todo set ixeal one
  users.users.teto.openssh.authorizedKeys.keyFiles = [
    ../../../hosts/wsl/ixeal.pub
    # cant read if not in repo so
    # "${secretsFolder}/ssh/id_rsa.pub"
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

    pkgs.heidisql

    pkgs.mcp-hub
    # to get autocompletion https://wiki.nixos.org/wiki/Mysql ?
    # pkgs.mycli #  - pycryptodomex~=3.23.0 not satisfied by version 3.24.1
  ];

  # root CA "CN=ixeal": PEM kept in git-crypted secrets.nix to keep it out of the public repo
  security.pki.certificates = [ secrets.ixeal.caCert ];

  # temporary hack

  # now fixed ips
  #     192.168.6.70 p7 open-webui.p7 llama.p7 comfyui.p7 sd.p7 docling.p7
  #     192.168.6.71 spark


  networking.extraHosts = ''
    # systemd-resolved n'ajoute les domaines de recherche qu'aux noms sans point,
    # donc "open-webui.p7" ne devient jamais "open-webui.p7.ixeal.local" : on les déclare ici
    192.168.6.186  monitoring monitoring.ixeal.local
  '';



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
