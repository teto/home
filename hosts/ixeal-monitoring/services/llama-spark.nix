# Prometheus scrapes the metrics of spark's llama.cpp (router mode, port 9931, `metrics = true`
# in hosts/wsl/services/llamacpp.nix). llama.cpp cannot push metrics, so this host pulls them.
#
# In router mode /metrics belongs to each model: GET /metrics?model=<name>. Without autoload=false,
# every scrape would load the model, so each model is a target scraped with autoload=false:
# a model that isn't loaded answers 400, and its `up` is 0 (it doubles as a "loaded" indicator).
{ lib, ... }:
let
  # TODO retreive address from the spark config instead ?
  sparkAddress = "192.168.6.71:9931";

  # TODO fetch names automatically
  # models = builtins.attrNames (import ../../wsl/services/llama-models.nix lib);
  models = [ "qwen3-35b-a3b-mtp-moe" ];
in
{
  services.prometheus.scrapeConfigs = [
    {
      job_name = "llama-cpp";
      metrics_path = "/metrics";
      params.autoload = [ "false" ];
      scrape_interval = "15s";
      static_configs = map (model: {
        targets = [ sparkAddress ];
        labels = {
          host = "spark";
          inherit model;
        };
      }) models;
      relabel_configs = [
        {
          # pass the target's model label as the ?model= query parameter
          source_labels = [ "model" ];
          target_label = "__param_model";
        }
        {
          # all targets share the same address: tell them apart in `instance`
          source_labels = [
            "host"
            "model"
          ];
          separator = "/";
          target_label = "instance";
        }
      ];
    }
  ];
}
