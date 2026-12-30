# The shared grafana.nix only listens on loopback (on p7, open-webui runs on the same machine).
# Here the telemetry comes from other machines, so the OTLP collector accepts it from the LAN.
# Prometheus, Loki, Tempo and Grafana stay on loopback; Grafana is reached through nginx.
{ lib, ... }:
{
  services.opentelemetry-collector.settings.receivers.otlp.protocols = {
    grpc.endpoint = lib.mkForce "0.0.0.0:4317";
    http.endpoint = lib.mkForce "0.0.0.0:4318";
  };

  networking.firewall.allowedTCPPorts = [
    4317 # OTLP/gRPC
    4318 # OTLP/HTTP
  ];
}
