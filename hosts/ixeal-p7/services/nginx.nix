# Reverse proxy for the services of p7.
# The *.p7.ixeal.local names must resolve to 192.168.6.70 on the LAN DNS (192.168.6.60).
{ config, flakeSelf, ... }:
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

  fqdn = config.networking.fqdnOrHostName;

  # short names (open-webui.p7) are resolved via /etc/hosts on the clients, see profiles/ixeal
  mkServerAliases = prefix: [
    "${prefix}.${fqdn}"
    "${prefix}.${config.networking.hostName}"
  ];

in
{
  imports = [ flakeSelf.nixosModules.nginx ];

  services.nginx = {
    enable = true;
    recommendedProxySettings = true; # Host, X-Forwarded-*, etc.
    recommendedOptimisation = true;
    recommendedGzipSettings = true;

    # uploads of models/documents through open-webui and big prompts to llama
    clientMaxBodySize = "512m";

    # error page for unknown names, instead of the first virtual host
    addCatchAllPage = true;

    virtualHosts.llamacpp = {
      serverAliases = mkServerAliases "llama";
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString llamaPort}";
        proxyWebsockets = true;
        extraConfig = streamingConfig;
      };
    };

    virtualHosts.open-webui = {

      serverAliases = mkServerAliases "open-webui";

      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString openWebuiPort}";
        # open-webui uses websockets (socket.io) for chat events
        proxyWebsockets = true;
        extraConfig = streamingConfig;
      };
    };

    virtualHosts.comfyui = {
      serverAliases = mkServerAliases "comfyui";
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString config.services.comfyui.port}";
        # progress and previews go through /ws, which can stay idle during long generations
        proxyWebsockets = true;
        extraConfig = streamingConfig;
      };
    };

    virtualHosts.harmonia = {
      serverAliases = mkServerAliases "cache";
      locations."/" = {
        proxyPass = "http://${config.services.harmonia.cache.settings.bind}";
        # NARs of CUDA packages can be several GB
        extraConfig = ''
          proxy_buffering off;
          proxy_read_timeout 1h;
        '';
      };
    };

    virtualHosts.docling = {
      serverAliases = mkServerAliases "docling";
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString config.services.docling-serve.port}";
        # async task status can be followed over websockets (/v1/status/ws/…)
        proxyWebsockets = true;
        # synchronous conversions of big PDFs can take minutes
        extraConfig = streamingConfig;
      };
    };

  };

  networking.firewall.allowedTCPPorts = [ 80 ];
}
