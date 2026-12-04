{ config, ... }:
{
  services.open-webui = {
    enable = true;
    openFirewall = true;
    host = "0.0.0.0";
    # port = 8080;

    environment = {
      # Re-read these variables on every start instead of only seeding the DB on
      # first boot. Settings changed in the admin UI are reset on restart.
      ENABLE_PERSISTENT_CONFIG = "False";

      # Accounts
      ENABLE_SIGNUP = "True";
      DEFAULT_USER_ROLE = "user"; # upstream default: "pending" (admin approval)

      DEFAULT_INTERFACE_SETTINGS = builtins.toJSON {
        system = ''
          Tu es une IA au service des employés de la société Nutrixéal. Cette société est la pionnière français de la nutraceutique depuis 2008. Nutrixeal est spécialisé dans le développement et la fabrication de suppléments nutritionnels de haute qualité, formulés à partir d'actifs concentrés et purifiés, sans ingrédient ou excipient controversé.
          La date du jour est le {{CURRENT_DATE}}.
        '';
    "textScale"= 1.2;
    "showChangelog"= false;
    "widescreenMode"= true;
      };

      # Backends: llama.cpp server (OpenAI-compatible), no ollama on this host
      ENABLE_OLLAMA_API = "False";
      OPENAI_API_BASE_URL = "http://127.0.0.1:${toString config.services.llama-cpp.settings.port}/v1";
      # DEFAULT_MODELS = "";

      # Document extraction (xlsx, pdf, docx…) through the local docling-serve
      CONTENT_EXTRACTION_ENGINE = "docling";
      DOCLING_SERVER_URL = "http://127.0.0.1:${toString config.services.docling-serve.port}";

      # Default permissions for every user (admins bypass them)
      USER_PERMISSIONS_CHAT_FILE_UPLOAD = "True";
      USER_PERMISSIONS_FEATURES_CODE_INTERPRETER = "True";

      # Privacy (the module sets these by default; redefining `environment` drops them)
      ANONYMIZED_TELEMETRY = "False";
      DO_NOT_TRACK = "True";
      SCARF_NO_ANALYTICS = "True";
    };

    # Secrets (WEBUI_SECRET_KEY, OPENAI_API_KEY…) belong in a file outside the store:
    # environmentFile = "/run/secrets/open-webui.env";
  };
}
