# Reverse proxy for the services of p7.
# The *.p7.ixeal.local names must resolve to 192.168.6.70 on the LAN DNS (192.168.6.60).
{ config, ... }:
let
  llamaPort = config.services.llama-cpp.settings.port;
  openWebuiPort = config.services.open-webui.port;

  # Both backends stream tokens (SSE): don't buffer responses, and allow long generations.
  streamingConfig = ''
    proxy_buffering off;
    proxy_cache off;
    proxy_read_timeout 1h;
    proxy_send_timeout 1h;
  '';
in
{
  services.nginx = {
    enable = true;
    recommendedProxySettings = true; # Host, X-Forwarded-*, etc.
    recommendedOptimisation = true;
    recommendedGzipSettings = true;

    # uploads of models/documents through open-webui and big prompts to llama
    clientMaxBodySize = "512m";

    virtualHosts."llama.p7.ixeal.local" = {
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString llamaPort}";
        proxyWebsockets = true;
        extraConfig = streamingConfig;
      };
    };

    virtualHosts."open-webui.p7.ixeal.local" = {
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString openWebuiPort}";
        # open-webui uses websockets (socket.io) for chat events
        proxyWebsockets = true;
        extraConfig = streamingConfig;
      };
    };
  };

  networking.firewall.allowedTCPPorts = [ 80 ];
}
