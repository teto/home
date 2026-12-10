# Started as system service
{
  config,
  lib,
  pkgs,
  ...
}:
let

  mcpServerModule = lib.types.submodule [
    lib.hm.mcp.serverModule
    { freeformType = pkgs.jsonFormat.type; }
  ];

  jsonFormat = pkgs.formats.json { };

  mcpServers = {
    # mariadb-shell

    # mariadb-shell = {
    #   # https://mariadb.com/docs/tools/community/mariadb-shell/mcp-server/configuring-access
    #   # -- mcp start-server ?
    #   # Each server is either a local (stdio) server via command or a remote (HTTP/SSE) server via url.
    #   command = "${lib.getExe pkgs.mariadb-shell}";
    #   args = [
    #     "--"
    #     "mcp"
    #     "start-server"
    #     "--transport=stdio"
    #   ];
    # };

    mariadb = {

      # --config ./dbhub-config.toml  --transport http --port 8083
      command = "${lib.getExe pkgs.dbhub}";
      args = [
        "--config"
        # move to secrets / writeFile
        "/home/teto/dbhub-config.toml"
        "--transport"
        "stdio"
        # only with http mode, not accepted by llama
        # "--port"
        # "8083"
      ];
    };

    #
    # - excel-mcp-server by haris-musa (Python, built on openpyxl): reads and writes workbooks, sheets, ranges, formulas and charts. No Excel installation needed.
    # claude mcp add excel -- uvx excel-mcp-server stdio
    # - @negokaz/excel-mcp-server (Go, distributed through npm): reads and writes ranges and pages through large sheets. Formula and screenshot features only work on Windows.
    # claude mcp add excel -- npx -y @negokaz/excel-mcp-server
    # - markitdown-mcp (Microsoft): converts .xlsx, .docx, .pdf and other formats to Markdown. Good when you only need to read the contents.
    markitdown-mcp = {
      command = "${lib.getExe pkgs.markitdown-mcp}";
    };
  };

  mcpJson = jsonFormat.generate "mcp.json" {
    mcpServers = lib.mapAttrs (
      _: server:
      lib.hm.mcp.transformMcpServer {
        inherit server;
        extraTransforms = [ lib.hm.mcp.addType ];
        exclude = [ "serverUrl" ];
      }
    ) mcpServers;
  };

  qwen-vl-30b-a3b-Q4 = {
    hf = "unsloth/Qwen3-VL-30B-A3B-Thinking-GGUF:UD-Q4_K_XL";
  };

  gemma4-12b-with-mcp = lib.llms.presets.gemma4-12b // {
    alias = "gemna-with-mcp";
    "mcp-servers-config" = "${mcpJson}";
  };
  # is it per-provider ?

  # llama-server has no --system-prompt: wrap the model's chat template so that it inserts
  # `prompt` as system message when the client sends none (a client system message wins,
  # e.g. open-webui's). `template` must be the model's own template (curl /props?model=...),
  # re-extract it when changing the model/quant.
  withDefaultSystemPrompt =
    {
      name,
      template,
      prompt,
    }:
    pkgs.writeText "${name}.jinja" (
      ''
        {#- default system prompt, used when the client sends none -#}
        {%- set default_system = ${builtins.toJSON prompt} ~ strftime_now("%d/%m/%Y") ~ "." -%}
        {%- if not messages or messages[0]['role'] not in ['system', 'developer'] -%}
            {%- set messages = [{'role': 'system', 'content': default_system}] + messages -%}
        {%- endif -%}
      ''
      + builtins.readFile template
    );

  intranet-admin-default = lib.llms.presets.gemma4-12b // {
    # alias = "intranet-admin-default";
  #   chat-template-file = "${withDefaultSystemPrompt {
  #     name = "intranet-admin-default";
  #     # extracted from p7's llama-server (build b12774)
  #     template = ./templates/gemma4-12b.jinja;
  #     prompt = builtins.readFile ../nutrixeal-prompt.txt + "\nLa date du jour est le ";
  #   }}";
  };

  adv-default = lib.llms.presets.gemma4-12b // {
    # alias = "adv-default";
    # chat-template-file = "${withDefaultSystemPrompt {
    #   name = "adv-default";
    #   # extracted from p7's llama-server (build b12774)
    #   template = ./templates/gemma4-12b.jinja;
    #   prompt = builtins.readFile ../nutrixeal-adv-prompt.txt;
    # }}";
  };


  presetsFile =
    pkgs.writeText "p7-presets.ini"
      # "TOTO";
      (
        lib.llms.toPresetsIni {
          "*" = {
            fit = "on";

            # minimal size accepted (default to 4096)
            fit-ctx = 30000;
          };

          # override the chat-template ?
          # chat-template-kwargs={"reasoning_effort":"high"}
          inherit (lib.llms.presets)
            qwen3-35b-a3b-mtp-moe
            # "qwen3.8-27b-dense" # too big it seems
            qwen3-14b-dense
            qwen3-35b-a3b-thinking
            gemma4-12b
            pixtral-12b

            # too big for the p7
            # "Mistral-Medium-3.5-128B"
            # gpt-oss-120b-hf # not enough memory
            ;

          inherit
            gemma4-12b-with-mcp
            intranet-admin-default
            adv-default
            qwen-vl-30b-a3b-Q4
            ;
        }
      );

in
{
  # https://github.com/ggml-org/llama.cpp/blob/master/docs/preset.md:
  # only global section is read from it so we still need models-preset
  # environment.etc."llama.cpp/config.ini.template".source = ../spark-presets.ini;

  services.llama-cpp = {
    enable = true;
    openFirewall = true;

    # can I tweak start ? or put commands into preset ?

    # make sure we have the cuda version
    settings = {
      # models-dir = "/home/teto/llama-models";
      # ; only keep  '--models-max' loaded in memory
      # models-max = 1;
      models-preset = presetsFile;

      # enabling MCP without these options triggers an issue:
      # E srv  server_setup: set --api-key, bind to 127.0.0.1, or pass --allow-unauthenticated-tools on a trusted network
      # E srv  server_setup: security: server tools, MCP servers or MCP proxy are enabled on a non-loopback address without an API key
      allow-unauthenticated-tools = true;
      "mcp-servers-config" = "${mcpJson}";
      ui-mcp-proxy = true;
      host = "0.0.0.0";
      port = 9931;
    };
  };

}
