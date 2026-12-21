# Started as system service
{
  # config,
  lib,
  pkgs,
  ...
}:
let
  presetsFile = pkgs.writeText "spark-presets.ini" (
    lib.llms.toPresetsIni {
      inherit (lib.llms.presets)
        qwen3-35b-a3b-mtp-moe
        "qwen3.8-27b-dense"
        "Mistral-Medium-3.5-128B"
        qwen3-14b-dense
        qwen3-35b-a3b-thinking
        gemma4-12b
        ;

      # open-webui has option to prefix model
      # "spark/gpt-oss-120b-hf" = lib.llms.presets.gpt-oss-120b-hf;
      gpt-oss-120b-hf = lib.llms.presets.gpt-oss-120b-hf // {
        fit = "on";
        c = "20000"; # just to test
      };
    }

  );
in
{

  # https://github.com/ggml-org/llama.cpp/blob/master/docs/preset.md:
  # only global section is read from it so we still need models-preset
  environment.etc."llama.cpp/config.ini.template".source = ./spark-presets.ini;

  services.llama-cpp = {
    enable = true;
    openFirewall = true;

    settings = {
      # only keep  '--models-max' loaded in memory
      models-max = 2;
      # models-preset = "${./spark-presets.ini}";
      metrics = true;
      models-preset = presetsFile;
      host = "0.0.0.0";
      port = 9931;
    };
  };

  # to use all of it
  # sous wsl ca kill la VM
  # systemd.services.llama-cpp.environment.GGML_CUDA_ENABLE_UNIFIED_MEMORY = "1";
}
