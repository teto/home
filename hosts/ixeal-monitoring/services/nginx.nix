# Reverse proxy for the services of the monitoring host.
# The *.monitoring.ixeal.local names must resolve to this machine on the LAN DNS (192.168.6.60).
{ config, ... }:
let
  fqdn = config.networking.fqdnOrHostName;

  mkServerAliases = prefix: [
    "${prefix}.${fqdn}"
    "${prefix}.${config.networking.hostName}"
  ];
in
{
  services.nginx = {
    enable = true;
    recommendedProxySettings = true; # Host, X-Forwarded-*, etc.
    recommendedOptimisation = true;
    recommendedGzipSettings = true;

    virtualHosts.grafana = {
      serverAliases = mkServerAliases "grafana";
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString config.services.grafana.settings.server.http_port}";
        # Grafana Live
        proxyWebsockets = true;
      };
    };
  };

  networking.firewall.allowedTCPPorts = [ 80 ];
}
