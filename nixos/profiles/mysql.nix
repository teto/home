/*

From https://nixos.wiki/wiki/Mysql:

To create your first DB:
mysql -u root
ALTER USER 'root'@'localhost' IDENTIFIED BY 'toto';
FLUSH PRIVILEGES;
EXIT;

One can also run:
mariadb-shell mysql@localhost

*/
{ pkgs, ... }:
{

    # invalid documentation value: vim.NIL
    services.mysql  = {
      enable = true;
      package = pkgs.mariadb;
      # see https://github.com/mariadb-corporation/mariadb-shell-plugins/blob/main/mcp_plugin/README.md#configuration-mcpsetup for mcp configuration
      # mariadb-shell -- mcp setup
    };

}
