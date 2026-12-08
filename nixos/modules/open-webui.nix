# Extends the nixpkgs open-webui module with a typed list of OpenAI-compatible
# providers, turned into OPENAI_API_BASE_URLS.
{
  config,
  lib,
  ...
}:
let
  cfg = config.services.open-webui;

  providerType = lib.types.submodule {
    options = {
      name = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "llama-cpp";
        description = "Label for this provider. Only used for documentation; open-webui does not read it.";
      };

      url = lib.mkOption {
        type = lib.types.strMatching "https?://[^;]+";
        example = "http://127.0.0.1:8080/v1";
        description = "Base URL of the OpenAI-compatible API, usually ending in /v1.";
      };
    };
  };
in
{
  options.services.open-webui.llmProviders = lib.mkOption {
    type = lib.types.listOf providerType;
    default = [ ];
    example = lib.literalExpression ''
      [
        { name = "llama-cpp"; url = "http://127.0.0.1:8012/v1"; }
        { name = "openai"; url = "https://api.openai.com/v1"; }
      ]
    '';
    description = ''
      OpenAI-compatible providers used by open-webui.
      They are exported, in order, to `services.open-webui.environment.OPENAI_API_BASE_URLS`.
      If the providers need keys, set OPENAI_API_KEYS in `environmentFile`, in the same order.
    '';
  };

  config = lib.mkIf (cfg.enable && cfg.llmProviders != [ ]) {
    services.open-webui.environment.OPENAI_API_BASE_URLS =
      # open-webui splits this variable on ";" (see backend/open_webui/config.py)
      lib.concatMapStringsSep ";" (p: p.url) cfg.llmProviders;
  };
}
