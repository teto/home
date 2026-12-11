/*
  Utilities to deal with llama.cpp

  chat_template
  # --media-allow-private-urls
  # --mcp-servers-config
  # --no-webui
  # --tools-runtime to run code in podman for instance

    -fitt, --fit-target MiB0,MiB1,MiB2,...
            target margin per device for --fit, comma-separated list of values, single value is broadcast across all  devices,
            default: 1024
*/
{ lib }:
let
  modelsDir = "/home/teto/llama-models";

  reasoningBudgetMessage = ''"Exceeded reasoning budget"'';

  # split into vision / ocr models
  # spark-level / ocr
  ocrModels = {

    pixtral-12b = {
      hf = "ggml-org/pixtral-12b-GGUF:Q4_K_M";
    };


    # SmolDoclingsmoldocling
    #
    # Lightweight DocTags model optimized for document conversion (256M parameters)
    # Granite-Doclinggranite_docling

    # TODO add gguf for
    # SmolVLM-256M
    # Granite-Vision-3.3-2B
  };

  presets = {

    pixtral-12b = {
      hf = "ggml-org/pixtral-12b-GGUF:Q4_K_M";
      # The GGUF's Jinja template rejects non-alternating roles (raise_exception), which
      # breaks llama.cpp's automatic chat-parser generation at load time. Use the
      # built-in (non-Jinja) mistral formatter instead. Side effect: no tool calling.
      jinja = "off";
    };

    # https://huggingface.co/unsloth/Qwen3.8-Flash-Next-GGUF
    "qwen3.8-flash-next" = {
      # hf = "unsloth/Qwen3.8-Flash-Next-GGUF";
      hf = "unsloth/Qwen3.8-Flash-Next-GGUF/UD-IQ4_XS/Qwen3.8-Flash-Next-UD-IQ4_XS-00001-of-00004.gguf";
      # hf download hf://unsloth/Qwen3.8-Flash-Next-GGUF/UD-IQ4_XS/Qwen3.8-Flash-Next-UD-IQ4_XS-00001-of-00004.gguf
    };

    "Mistral-Medium-3.5-128B" = {
      hf = "unsloth/Mistral-Medium-3.5-128B-GGUF:UD-Q5_K_XL";
    };

    # doesnt work well
    # ministral3-3b-q4 = {
    #   m = "mistralai_Ministral-3-3B-Instruct-2512-GGUF_Ministral-3-3B-Instruct-2512-Q4_K_M.gguf";
    # };

    devstral2-24b-iq2 = {
      m = "${modelsDir}/mistralai_Devstral-Small-2-24B-Instruct-2512-IQ2_M.gguf";
      ctx-size = 20000;
      # tokens allowed for reasoning
      reasoning-budget = 4000;
      reasoning-budget-message = reasoningBudgetMessage;
    };

    gemma4-12b = {
      hf = "unsloth/gemma-4-12b-it-GGUF:UD-Q4_K_XL";
    };

    # qwen2.5-7b-coder = {
    #   m = "${modelsDir}/qwen2.5-coder-7b-instruct-q8_0.gguf";
    # };

    # "qwen3.6-27b-dense" = {
    #   hf = "unsloth/Qwen3.6-27B-GGUF";
    #   # https://unsloth.ai/docs/models/qwen3.6#mtp-guide#mtp-benchmarks
    #   temperature = "0.6";
    #   # experts number from 8 to 4 in Qwen 3.6 35b
    #   # n-cpu-moe = 4;
    #   alias = "qwen3.6-dense";
    #   # either an exact number, 'auto', or 'all' (default: auto)
    #   n-gpu-layers = "all";
    #   ctx-size = 60000;
    #   # keeps the KV cache in RAM. It will be slower, but saves VRAM
    #   kv-offload = false;
    #   # spec-type = "draft-mtp";
    #   reasoning-budget = 2000;
    #   reasoning-budget-message = reasoningBudgetMessage;
    # };

    "qwen3.8-27b-dense" = {
      hf = "unsloth/Qwen3.8-27B-GGUF";
      # https://unsloth.ai/docs/models/qwen3.6#mtp-guide#mtp-benchmarks
      # temperature = 0.6;
      # n-cpu-moe = 4;
      alias = "qwen3.8-dense";
      # either an exact number, 'auto', or 'all' (default: auto)
      # n-gpu-layers = 20;
      ctx-size = 60000;
      # keeps the KV cache in RAM. It will be slower, but saves VRAM
      kv-offload = false;
      # spec-type = "draft-mtp";
    };

    gpt-oss-120b-hf = {
      # ggml-org one seems broken/weird
      # hf = "ggml-org/gpt-oss-120b-GGUF";
      hf = "unsloth/gpt-oss-120b-GGUF:F16";
      batch-size = 2048;
      ubatch-size = 2048;
      top-p = "1.0";
      top-k = 0;
      min-p = "0.01";
      temp = "1.0";
      chat-template-kwargs = builtins.toJSON { reasoning_effort = "high"; };
    };

    qwen3-14b-dense = {
      hf = "unsloth/Qwen3-14B-GGUF";
      fit = "off";
    };

    # MoE model
    qwen3-35b-a3b-thinking = {
      # mtp version => need latest server
      hf = "unsloth/Qwen3.6-35B-A3B-MTP-GGUF";
      # c = 120000;
      # n-cpu-moe = 30;
      # temp = 0.6;
      # top-p = 0.95;
      # ctx-size = 8192;
    };

    qwen3-35b-a3b-mtp-moe = {
      # hf = "unsloth/Qwen3.6-35B-A3B-MTP-GGUF:UD-Q4_K_X";
      hf = "unsloth/Qwen3.6-35B-A3B-MTP-GGUF:UD-Q8_K_XL";
      ngl = 99;
      # c = 120000;
      # fa = "on";
      np = 1;
      spec-type = "draft-mtp";
      spec-draft-n-max = 2;
      # fit = "off";
    };
  };
in
{
  inherit presets;
  inherit ocrModels;

  # render presets (or a variant of them) back to the ini format llama-server expects
  toPresetsIni = lib.generators.toINI { };

  # presetsIni = lib.generators.toINI { } presets;
}
