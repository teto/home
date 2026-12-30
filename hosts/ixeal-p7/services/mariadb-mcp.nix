# MariaDB MCP server (mariadb-shell), used by open-webui at http://127.0.0.1:8084/mcp.
# Users/connections are configured imperatively, see nixos/modules/mariadb-mcp.nix:
#   sudo mariadb-mcp-setup --multiTenant=true
#   sudo mariadb-mcp-setup --addUser=open-webui --name="Open WebUI"
#   sudo mariadb-mcp-setup --user=open-webui --addConnection=user@localhost:3306
{ flakeSelf, ... }:
{
  imports = [ flakeSelf.nixosModules.mariadb-mcp ];

  services.mariadb-mcp = {
    enable = true;
    host = "0.0.0.0";
    openFirewall = true;
    port = 8084;
    checkUser = "open-webui";

    # Added to the system prompt when the tool is enabled in the conversation
    instructions = builtins.readFile ../mariadb-prompt.txt;
  };
}
