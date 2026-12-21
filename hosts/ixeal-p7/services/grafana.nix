# Observability stack (shared by p7 and ixeal-monitoring), fed by OpenTelemetry exports,
# e.g. open-webui's:
#
#   open-webui --OTLP/gRPC--> otel collector (127.0.0.1:4317, :4318 for OTLP/HTTP)
#                               ├── traces  --> Tempo      (127.0.0.1:3200)
#                               ├── metrics --> Prometheus (127.0.0.1:9090, native OTLP receiver)
#                               └── logs    --> Loki       (127.0.0.1:3100, native OTLP endpoint)
#   Grafana (127.0.0.1:3000, http://grafana.<fqdn> via nginx) queries all three.
#
# Everything listens on loopback only; nginx is the single entry point.
{ config, pkgs, ... }:
let
  ports = {
    grafana = 3000;
    prometheus = 9090;
    loki = 3100;
    lokiGrpc = 9097; # Loki and Tempo both default to 9095
    tempo = 3200;
    tempoGrpc = 9096;
    # Tempo's own OTLP receiver; the collector owns the standard 4317/4318
    tempoOtlpGrpc = 4417;
    otlpGrpc = 4317;
    otlpHttp = 4318;
  };

  grafanaDomain = "grafana.${config.networking.fqdnOrHostName}";

  grafanaSecretKeyFile = "${config.services.grafana.dataDir}/secret_key";
in
{
  # Single OTLP entry point, fanning out to the three backends.
  services.opentelemetry-collector = {
    enable = true;
    settings = {
      receivers.otlp.protocols = {
        grpc.endpoint = "127.0.0.1:${toString ports.otlpGrpc}";
        http.endpoint = "127.0.0.1:${toString ports.otlpHttp}";
      };

      processors.batch = { };

      exporters = {
        "otlp/tempo" = {
          endpoint = "127.0.0.1:${toString ports.tempoOtlpGrpc}";
          tls.insecure = true;
        };
        "otlphttp/prometheus".endpoint = "http://127.0.0.1:${toString ports.prometheus}/api/v1/otlp";
        "otlphttp/loki".endpoint = "http://127.0.0.1:${toString ports.loki}/otlp";
      };

      service.pipelines = {
        traces = {
          receivers = [ "otlp" ];
          processors = [ "batch" ];
          exporters = [ "otlp/tempo" ];
        };
        metrics = {
          receivers = [ "otlp" ];
          processors = [ "batch" ];
          exporters = [ "otlphttp/prometheus" ];
        };
        logs = {
          receivers = [ "otlp" ];
          processors = [ "batch" ];
          exporters = [ "otlphttp/loki" ];
        };
      };
    };
  };

  services.prometheus = {
    enable = true;
    listenAddress = "127.0.0.1";
    port = ports.prometheus;
    retentionTime = "30d";
    extraFlags = [ "--web.enable-otlp-receiver" ];
  };

  services.loki = {
    enable = true;
    configuration = {
      auth_enabled = false;
      server = {
        http_listen_address = "127.0.0.1";
        http_listen_port = ports.loki;
        grpc_listen_address = "127.0.0.1";
        grpc_listen_port = ports.lokiGrpc;
      };
      common = {
        path_prefix = config.services.loki.dataDir;
        replication_factor = 1;
        instance_addr = "127.0.0.1";
        ring.kvstore.store = "inmemory";
        storage.filesystem = {
          chunks_directory = "${config.services.loki.dataDir}/chunks";
          rules_directory = "${config.services.loki.dataDir}/rules";
        };
      };
      schema_config.configs = [
        {
          from = "2026-01-01";
          store = "tsdb";
          object_store = "filesystem";
          schema = "v13";
          index = {
            prefix = "index_";
            period = "24h";
          };
        }
      ];
      limits_config = {
        allow_structured_metadata = true; # required by the OTLP endpoint
        retention_period = "30d";
      };
      compactor = {
        working_directory = "${config.services.loki.dataDir}/compactor";
        retention_enabled = true;
        delete_request_store = "filesystem";
      };
      analytics.reporting_enabled = false;
    };
  };

  # Tempo 3 defaults many paths to /var/tempo, which the service (DynamicUser,
  # StateDirectory=tempo) cannot write: keep everything under /var/lib/tempo.
  services.tempo = {
    enable = true;
    settings = {
      live_store = {
        wal.path = "/var/lib/tempo/live-store/traces";
        shutdown_marker_dir = "/var/lib/tempo/live-store/shutdown-marker";
      };
      block_builder.wal.path = "/var/lib/tempo/block-builder/traces";
      backend_scheduler.local_work_path = "/var/lib/tempo/backend-scheduler";
      server = {
        http_listen_address = "127.0.0.1";
        http_listen_port = ports.tempo;
        grpc_listen_address = "127.0.0.1";
        grpc_listen_port = ports.tempoGrpc;
      };
      distributor.receivers.otlp.protocols.grpc.endpoint = "127.0.0.1:${toString ports.tempoOtlpGrpc}";
      storage.trace = {
        backend = "local";
        local.path = "/var/lib/tempo/traces";
        wal.path = "/var/lib/tempo/wal";
      };
      backend_worker.compaction.block_retention = "720h"; # 30 days (Tempo 3 moved it out of `compactor`)
      usage_report.reporting_enabled = false;
    };
  };

  services.grafana = {
    enable = true;
    settings = {
      server = {
        http_addr = "127.0.0.1";
        http_port = ports.grafana;
        domain = grafanaDomain;
        root_url = "http://${grafanaDomain}/";
        enforce_domain = false;
      };
      # generated on first start by the ExecStartPre below, kept out of the Nix store
      security.secret_key = "$__file{${grafanaSecretKeyFile}}";
      analytics = {
        reporting_enabled = false;
        check_for_updates = false;
        check_for_plugin_updates = false;
      };
    };

    provision = {
      enable = true;
      datasources.settings.datasources = [
        {
          name = "Prometheus";
          uid = "prometheus";
          type = "prometheus";
          url = "http://127.0.0.1:${toString ports.prometheus}";
          isDefault = true;
        }
        {
          name = "Loki";
          uid = "loki";
          type = "loki";
          url = "http://127.0.0.1:${toString ports.loki}";
          # turn trace ids found in open-webui logs into links to Tempo
          jsonData.derivedFields = [
            {
              name = "TraceID";
              matcherType = "label";
              matcherRegex = "trace_id";
              datasourceUid = "tempo";
              url = "\${__value.raw}";
            }
          ];
        }
        {
          name = "Tempo";
          uid = "tempo";
          type = "tempo";
          url = "http://127.0.0.1:${toString ports.tempo}";
          jsonData = {
            tracesToLogsV2 = {
              datasourceUid = "loki";
              filterByTraceID = true;
            };
            serviceMap.datasourceUid = "prometheus";
          };
        }
      ];
    };
  };

  systemd.services.grafana.serviceConfig.ExecStartPre = [
    # runs as the grafana user, before Grafana reads the key
    (pkgs.writeShellScript "grafana-secret-key" ''
      if [ ! -s ${grafanaSecretKeyFile} ]; then
        umask 077
        ${pkgs.coreutils}/bin/head -c 32 /dev/urandom | ${pkgs.coreutils}/bin/base64 > ${grafanaSecretKeyFile}
      fi
    '')
  ];
}
