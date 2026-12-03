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

    mariadb-shell = {
      # https://mariadb.com/docs/tools/community/mariadb-shell/mcp-server/configuring-access
      # -- mcp start-server ?
      # Each server is either a local (stdio) server via command or a remote (HTTP/SSE) server via url.
      command = "${lib.getExe pkgs.mariadb-shell}";
      args = [
        "--"
        "mcp"
        "start-server"
        "--transport=stdio"
      ];
    };

  };

  jsonFile = jsonFormat.generate "mcp.json" {
    mcpServers = lib.mapAttrs (
      _: server:
      lib.hm.mcp.transformMcpServer {
        inherit server;
        extraTransforms = [ lib.hm.mcp.addType ];
        exclude = [ "serverUrl" ];
      }
    ) mcpServers;
  };

  presetsFile =
    pkgs.writeText "p7-presets.ini"
      # "TOTO";
      (
        lib.llms.toPresetsIni {

          # override the chat-template ?
          # chat-template-kwargs={"reasoning_effort":"high"}
          inherit (lib.llms.presets)
            qwen3-35b-a3b-mtp-moe
            "qwen3.8-27b-dense"
            # gpt-oss-120b-hf # not enough memory
            qwen3-14b-dense
            qwen3-35b-a3b-thinking
            gemma4-12b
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

      host = "0.0.0.0";
      port = 9931;
    };
  };

}
