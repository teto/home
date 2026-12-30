# Reverse proxy for the services of the monitoring host.
# The *.monitoring.ixeal.local names must resolve to this machine on the LAN DNS (192.168.6.60).
{ config, flakeSelf, ... }:
let
  fqdn = config.networking.fqdnOrHostName;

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

    # error page for unknown names, instead of the first virtual host
    addCatchAllPage = true;

    virtualHosts.grafana = {
      serverAliases = mkServerAliases "grafana";
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString config.services.grafana.settings.server.http_port}";
        # Grafana Live
        proxyWebsockets = true;
      };
    };
  };

  services.nginx.virtualHosts.uptime-kuma = {
    serverAliases = mkServerAliases "uptime";
    locations."/" = {
      proxyPass = "http://127.0.0.1:${config.services.uptime-kuma.settings.PORT}";
      # the UI talks to the server over socket.io
      proxyWebsockets = true;
    };
  };

  services.nginx.virtualHosts.gatus = {
    serverAliases = mkServerAliases "gatus";
    locations."/".proxyPass = "http://127.0.0.1:${toString config.services.gatus.settings.web.port}";
  };

  networking.firewall.allowedTCPPorts = [ 80 ];
}
