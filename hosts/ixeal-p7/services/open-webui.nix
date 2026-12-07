/*
https://docs.openwebui.com/reference/env-configuration/
When launching Open WebUI for the first time, all environment variables are treated equally and can be used to configure the application. However, for environment variables marked as ConfigVar, their values are persisted and stored internally.
To disable this behavior and force Open WebUI to always use your environment variables (ignoring the database), set ENABLE_PERSISTENT_CONFIG to False.


oenwebui also has pyodide to run code
*/ 
{ config, ... }:
{
  services.open-webui = {
    enable = true;
    openFirewall = true;
    host = "0.0.0.0";
    # port = 8080;

    environment = {

      # GLOBAL_LOG_LEVEL = "INFO";            # DEBUG | INFO (default) | WARNING | ERROR

      # Optional: log each API request, as JSON lines
      # AUDIT_LOG_LEVEL = "METADATA";        # NONE (default) | METADATA | REQUEST | REQUEST_RESPONSE

      # Re-read these variables on every start instead of only seeding the DB on
      # first boot. Settings changed in the admin UI are reset on restart.
      ENABLE_PERSISTENT_CONFIG = "False";


      # 
      # Source map error: No sources are declared in this source map.
      # Resource URL: http://p7:8080/_app/immutable/entry/start.Bj6K3h-j.js
      DEFAULT_LOCALE = "fr-FR";

      # Leave large tool definitions out of the request and let the model look them up on demand. Reduces prompt size when many tools are enabled.
# warnings
# [
#   {
#     "id": "59bac65d-053f-4b08-9a69-2119a88aab19",
#     "type": "warning",
#     "title": "",
#     "content": "",
#     "dismissible": true,
#     "timestamp": 1796661080,
#     "i18n": {
#       "en-US": {
#         "content": "test"
#       }
#     }
#   }
# ]

      ENABLE_CALENDAR = "False";

      ENABLE_FOLDERS = "True";

      ENABLE_SKILL_LAZY_LOADING = "True";

      ENABLE_MEMORIES = "False";

      # MCP_INITIALIZE_TIMEOUT = "10";

      # TODO export from manual one
      # TOOL_SERVER_CONNECTIONS =
      # - name: TOOL_SERVER_CONNECTIONS
      #   value: '[{"url": "http://localhost:8081", "path": "/some-server", "auth_type":
      #     "bearer", "key": "your-api-key", "config": {"enable": true}, "info": {"name":
      #     "Some Server", "description": "Some tool server"}}]'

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


  # not merged in nixpkgs yet
  services.oikb = {
    # fails because lack of configFile
    enable = false;

    openWebUiUrl = "http://localhost:8080";

    # environment
    # environmentFile = 
    # apiKeyFile

  };
}
