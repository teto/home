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
  # PDF / document parsing models (page image -> doctags/markdown/html/json).
  # Repos mirror hosts/ixeal-p7/services/embed-presets.ini (docling VLM presets).
  # NB: docling's `api` engine sends its HF repo id as "model": add
  # `alias = "<repo id>"` (or rename the section) when serving docling.
  ocrPresets = {

    pixtral-12b = {
      hf = "ggml-org/pixtral-12b-GGUF:Q4_K_M";
      # see presets.pixtral-12b: strict Jinja template breaks parser generation
      jinja = "off";
    };

    # SmolDocling (256M, DocTags): no GGUF with mmproj on HF, superseded by granite-docling

    # Granite-Docling (258M): docling's default VLM; outputs DocTags (layout, tables, code, formulas)
    granite-docling-258m = {
      hf = "ggml-org/granite-docling-258M-GGUF:Q8_0";
      mmproj-offload = "on";
    };

    # SmolVLM-256M: docling's default picture-description model (plaintext captions)
    # smolvlm-256m-instruct = {
    #   hf = "ggml-org/SmolVLM-256M-Instruct-GGUF:Q8_0";
    #   mmproj-offload = "on";
    # };

    # Granite-Vision-3.3-2B: document/chart understanding, markdown output
    "granite-vision-3.3-2b" = {
      hf = "ibm-granite/granite-vision-3.3-2b-GGUF:Q8_0";
      mmproj-offload = "on";
    };

    # chart -> CSV variant of the above
    "granite-vision-3.3-2b-chart2csv" = {
      hf = "ibm-granite/granite-vision-3.3-2b-chart2csv-preview-GGUF:Q8_0";
      mmproj-offload = "on";
    };

    # Granite-Vision-4.1-4B: docling's default chart-extraction model
    "granite-vision-4.1-4b" = {
      hf = "ibm-granite/granite-vision-4.1-4b-GGUF:Q8_0";
      mmproj-offload = "on";
    };

    # dedicated page -> markdown OCR models
    nanonets-ocr2-3b = {
      hf = "mradermacher/Nanonets-OCR2-3B-GGUF:Q8_0";
      mmproj-offload = "on";
      n-predict = 15000; # docling's max_tokens: full pages are long
    };

    glm-ocr = {
      hf = "ggml-org/GLM-OCR-GGUF:Q8_0";
      mmproj-offload = "on";
    };

    lightonocr-2-1b = {
      hf = "ggml-org/LightOnOCR-2-1B-GGUF:Q8_0";
      mmproj-offload = "on";
    };

    "mineru2.5-pro-1.2b" = {
      hf = "mradermacher/MinerU2.5-Pro-2604-1.2B-GGUF:Q8_0";
      mmproj-offload = "on";
    };

    # html output
    chandra-ocr-2 = {
      hf = "prithivMLmods/chandra-ocr-2-GGUF:Q4_K_M";
      mmproj-offload = "on";
      n-predict = 12384;
    };

    # layout + text as JSON
    "dots.ocr" = {
      hf = "ggml-org/dots.ocr-GGUF:Q8_0";
      mmproj-offload = "on";
      n-predict = 24000;
    };

    deepseek-ocr = {
      hf = "ggml-org/DeepSeek-OCR-GGUF:Q8_0";
      mmproj-offload = "on";
    };
  };

  # Embedding models (mirror hosts/ixeal-p7/services/embed-presets.ini).
  # NB: --embedding has no --no-embedding counterpart: set it per preset,
  # never in the [*] section, or every model becomes embedding-only.
  embeddingPresets = {

    embedding-gemma-300 = {
      hf = "unsloth/embeddinggemma-300m-GGUF";
      embedding = "on";
      batch-size = 2048;
      ubatch-size = 1024;
    };

    # docling chunking preset `granite_embedding_278m`: docling only uses its
    # tokenizer to size chunks; serving the matching model keeps chunk sizes
    # and embeddings consistent for RAG.
    # The section name is the HF repo id because docling sends it as "model".
    "ibm-granite/granite-embedding-278m-multilingual" = {
      hf = "bartowski/granite-embedding-278m-multilingual-GGUF:Q8_0";
      alias = "granite-embedding-278m-multilingual";
      embedding = "on";
    };
  };

  visualPresets = {

    qwen-vl-30b-a3b-Q4 = {
      hf = "unsloth/Qwen3-VL-30B-A3B-Thinking-GGUF:UD-Q4_K_XL";
    };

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

    gpt-oss-20b = {
      hf = "unsloth/gpt-oss-20b-GGUF";

    };

    gpt-oss-120b-hf = {
      # ggml-org one seems broken/weird
      # hf = "ggml-org/gpt-oss-120b-GGUF";
      hf = "unsloth/gpt-oss-120b-GGUF:F16";
      # batch-size = 2048;
      # ubatch-size = 2048;
      # top-p = "1.0";
      # top-k = 0;
      # min-p = "0.01";
      # temp = "1.0";
      # chat-template-kwargs = builtins.toJSON { reasoning_effort = "high"; };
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
  inherit ocrPresets;
  inherit embeddingPresets;
  inherit visualPresets;

  # render presets (or a variant of them) back to the ini format llama-server expects
  toPresetsIni = lib.generators.toINI { };

  # presetsIni = lib.generators.toINI { } presets;
}
