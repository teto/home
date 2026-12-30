# add
{ lib, pkgs, ... }:
{

  enable = true;

  # github:utensils/mcp-nixos
  servers = {

    # broken
    # nixos = {
    #   command = "${pkgs.mcp-nixos}/bin/mcp-nixos";
    # };

    # https://github.com/homeassistant-ai/ha-mcp
    # ha-mcp = {
    #   # Missing required environment variables:
    #   #   - HOMEASSISTANT_URL
    #   #   - HOMEASSISTANT_TOKEN
    #   command = "${lib.getExe pkgs.ha-mcp}";
    # header = { MY_API_KEY = "{env:MY_API_KEY}"; }
    # env =  { HOMEASSISTANT_URL: , HOMEASSISTANT_TOKEN }
    #
    # };

    # not sure that's the exact program
    # llama.cpp does not support 'previous_response_id'.
    # Error: ProviderResponseError: status 400 Bad Request: {"error":{"code":400,"message":"llama.cpp does not support 'previous_response_id'.","type":"invalid_request_error"}}
    mariadb-shell = {
      # https://mariadb.com/docs/tools/community/mariadb-shell/mcp-server/configuring-access
      # -- mcp start-server ?
      # Each server is either a local (stdio) server via command or a remote (HTTP/SSE) server via url.
      command = "${lib.getExe pkgs.mariadb-shell}";
      args = [
        "--"
        "mcp"
        "start-server"
        "--transport=stdio"
      ];
    };

    # everything = {
    #   command = "npx";
    #   args = [ "-y" "@modelcontextprotocol/server-everything" ];
    # };
    # context7 = {
    #   url = "https://mcp.context7.com/mcp";
    #   headers.CONTEXT7_API_KEY = "{env:CONTEXT7_API_KEY}";
    # };
    # codeberg = {
    #   command = "/path/to/forgejo-mcp";
    #   args = [ "transport" "stdio" "--url" "https://codeberg.org" ];
    #   env.FORGEJO_ACCESS_TOKEN.file = "/run/secrets/codeberg_token";
    # };
  };
}
