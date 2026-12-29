/*
  https://docs.openwebui.com/reference/env-configuration/
  When launching Open WebUI for the first time, all environment variables are treated equally and can be used to configure the application. However, for environment variables marked as ConfigVar, their values are persisted and stored internally.
  To disable this behavior and force Open WebUI to always use your environment variables (ignoring the database), set ENABLE_PERSISTENT_CONFIG to False.

  => il faut backup la config

  openwebui also has pyodide to run code

  Open WebUI offers each MCP tool to the model as <server ID>_<tool name>
*/
{
  config,
  pkgs,
  secrets,
  ...
}:
let 
  oiUrl = "http://open-webui.p7.ixeal.local";
in
{
  services.open-webui = {
    enable = true;

    # open-webui 0.14.3 imports HTTPX2ClientInstrumentor, which only exists since
    # opentelemetry-python-contrib 0.65b0 while nixpkgs still has 0.64b0: it crashes on startup when ENABLE_OTEL is set.
    # Only the tracing of httpx2 requests is lost.
    # TODO remove once nixpkgs has opentelemetry-instrumentation >= 0.65b0
    # package = pkgs.open-webui.overridePythonAttrs (old: {
    #   postPatch = (old.postPatch or "") + ''
    #     sed -i \
    #       -e '/^    HTTPX2ClientInstrumentor,$/d' \
    #       -e '/^        HTTPX2ClientInstrumentor()/,/^        )$/d' \
    #       backend/open_webui/utils/telemetry/instrumentors.py
    #   '';
    # });

    openFirewall = true;
    host = "0.0.0.0";
    # port = 8080;

    environment = {

      # GLOBAL_LOG_LEVEL = "INFO";            # DEBUG | INFO (default) | WARNING | ERROR

      # Optional: log each API request, as JSON lines
      # AUDIT_LOG_LEVEL = "METADATA";        # NONE (default) | METADATA | REQUEST | REQUEST_RESPONSE

      # Re-read these variables on every start instead of only seeding the DB on
      # first boot. Settings changed in the admin UI are reset on restart.
      ENABLE_PERSISTENT_CONFIG = "True";
      ADMIN_EMAIL = secrets.accounts.mail.ixeal.username;

      ENABLE_TOOL_SERVERS = "True";

      OPENAI_API_BASE_URLS = "127.0.0.1:9931/v1;spark.ixeal.local:9931/v1";

      # needs a specific dependency
      ENABLE_OTEL = "True";
      ENABLE_OTEL_TRACES = "True";
      ENABLE_OTEL_METRICS = "True";
      ENABLE_OTEL_LOGS = "True";
      OTEL_EXPORTER_OTLP_INSECURE = "True"; # Use insecure connection for OTLP, you may want to remove this in production
      # otel collector on the ixeal-monitoring host (OTLP/gRPC, see hosts/ixeal-monitoring/services/otlp.nix);
      # traces, metrics and logs all go there. Its DHCP address for now: switch to its DNS name once it has one.
      OTEL_EXPORTER_OTLP_ENDPOINT = "http://192.168.6.186:4317";
      OTEL_SERVICE_NAME = "open-webui";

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

      # Clears saved settings from the application database at startup. Open WebUI then imports DATA_DIR/config.json if present, renames it to old_config.json, and fills in missing settings from defaults, including environment variables. A legacy file can therefore supply settings after the reset. Set this flag only for the startup on which you want to discard saved settings.
      RESET_CONFIG_ON_START = "False";

      ENABLE_CALENDAR = "False";

      ENABLE_FOLDERS = "True";

      ENABLE_SKILL_LAZY_LOADING = "True";

      ENABLE_MEMORIES = "False";

      #
      #       # ROUTER_MODELS =
      # [
      #   {
      #     "id": "smart-router",
      #     "name": "Smart Router",
      #     "meta": {
      #       "routes": [
      #         { "model_id": "code-model", "pattern": "```|def |function " },
      #         { "model_id": "legal-model", "condition": "The user asks about contracts or legal questions" },
      #         { "model_id": "general-model" }
      #       ],
      #       "strategy": "first"
      #     },
      #     "config": {
      #       "decisions": {
      #         "api_base_url": "https://decisions.example.com/v1",
      #         "api_key": "<your key>",
      #         "model": "example-decisions-model",
      #         "threshold": 0.5,
      #         "prompt": ""
      #       }
      #     }
      #   }
      # ]
      # MCP_INITIALIZE_TIMEOUT = "10";

      # TODO export from manual one
      TOOL_SERVER_CONNECTIONS = builtins.toJSON [
        {
          type = "mcp"; # native MCP (Streamable HTTP); "openapi" for mcpo/OpenAPI servers
          url = "http://127.0.0.1:8083/mcp";
          auth_type = "none"; # or "bearer" + key
          config.enable = false;
          info = {
            id = "dbhub";
            name = "DBHub";
            description = "MariaDB via dbhub";
          };
        }
        {
          type = "mcp"; # native MCP (Streamable HTTP); "openapi" for mcpo/OpenAPI servers
          url = "http://127.0.0.1:8084/mcp";
          auth_type = "bearer"; # or "bearer" + key

          # better: keep it out of the Nix store via environmentFile on shared machines
          key = secrets.accounts.ixeal.open-webui-mariadb-mcp-api-key;
          config.enable = true;
          info = {
            id = "mariadb-shell";
            name = "mariadb-shell";
            description = "MariaDB via mariadb-shell";
          };
        }
      ];

      # TOOL_SERVER_CONNECTIONS = toJSON
      # [
      #   {"url"= "http://localhost:8083";
      #   "path"= "/some-server";
      #   "auth_type"= "bearer";
      #   "key"= "your-api-key"; "config": {"enable": true}, "info": {"name":
      #   "Some Server", "description": "Some tool server"}}
      # ]

      # ENABLE_AUTOCOMPLETE_GENERATION = "False";

      # default is 100 000
      TOOL_OUTPUT_MAX_CHARS = "100000";

      # - name: TOOL_SERVER_CONNECTIONS
      #   value: '[{"url": "http://localhost:8083", "path": "/some-server", "auth_type":
      #     "bearer", "key": "your-api-key", "config": {"enable": true}, "info": {"name":
      #     "Some Server", "description": "Some tool server"}}]'

      # Accounts
      ENABLE_SIGNUP = "False";
      DEFAULT_USER_ROLE = "user"; # upstream default: "pending" (admin approval)

      DEFAULT_INTERFACE_SETTINGS = builtins.toJSON {
        system = ''
          ${builtins.readFile ../nutrixeal-prompt.txt}
          La date du jour est le {{CURRENT_DATE}}.
        '';
        "textScale" = 1.2;
        "showChangelog" = false;
        "widescreenMode" = true;
      };

      # Backends: llama.cpp server (OpenAI-compatible), no ollama on this host
      ENABLE_OLLAMA_API = "False";

      ENABLE_IMAGE_GENERATION = "True";
      ENABLE_IMAGE_EDIT = "True";
      ENABLE_VIDEO_GENERATION = "True";

      OPENAI_API_BASE_URL = "http://127.0.0.1:${toString config.services.llama-cpp.settings.port}/v1";
      # DEFAULT_MODELS = "";

      # Document extraction (xlsx, pdf, docx…) through the local docling-serve
      # CONTENT_EXTRACTION_ENGINE= "external";
      # EXTERNAL_DOCUMENT_LOADER_URL

      CONTENT_EXTRACTION_ENGINE = "docling";
      DOCLING_SERVER_URL = "http://127.0.0.1:${toString config.services.docling-serve.port}";

      # Default permissions for every user (admins bypass them)
      USER_PERMISSIONS_CHAT_FILE_UPLOAD = "True";
      USER_PERMISSIONS_FEATURES_CODE_INTERPRETER = "True";

      # Privacy (the module sets these by default; redefining `environment` drops them)
      ANONYMIZED_TELEMETRY = "False";
      DO_NOT_TRACK = "True";
      SCARF_NO_ANALYTICS = "True";

      JWT_EXPIRES_IN = "3m";

      # disables downloading from HF
      # OFFLINE_MODE

      ENABLE_API_KEYS = "True";
      ENABLE_TOOL_PERMISSIONS = "True";

      # ENABLE_SKILL_LAZY_LOADING
      ENABLE_TOOL_CALL_LABELS = "True";
      # ajouter un reverse proxy pour cacher le port ?
      WEBUI_URL = oiUrl;
      WEBUI_SECRET_KEY = "toto";

    };

    # Secrets (WEBUI_SECRET_KEY, OPENAI_API_KEY…) belong in a file outside the store:
    # environmentFile = "/run/secrets/open-webui.env";
  };

  # not merged in nixpkgs yet
  services.oikb = {
    # fails because lack of configFile
    enable = false;

    # oiUrl /  "http://localhost:8080";
    openWebUiUrl = oiUrl;

    # environment
    # environmentFile =
    # apiKeyFile

  };
}
