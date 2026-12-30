{
  pkgs,
  flakeSelf,
  lib,
  # dotfilesPath,
  ...
}:
let
  # llama = pkgs.llama-cpp;
  llama = flakeSelf.inputs.llama-cpp.packages.${pkgs.stdenv.hostPlatform.system}.default;

  mcpServerModule = lib.types.submodule [
    lib.hm.mcp.serverModule
    { freeformType = pkgs.jsonFormat.type; }
  ];

  jsonFormat = pkgs.formats.json { };

  mcpServers = {
    # mariadb-shell

    # TODO Ideally I configure the mcp server connections declaratively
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

  # hehe = lib.generators.toINIWithGlobalSection {
  #
  #
  # };

  # --media-allow-private-urls
  # --mcp-servers-config
  # --no-webui
  # --tools-runtime to run code in podman for instance
  presetsFile = pkgs.writeText "tatooine-presets.ini" (
    lib.llms.toPresetsIni {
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

  # actually accessed via llama-swap instead ?
  instances = {

    default = {

      enable = true;
      createFishAbbr = true;
      package = llama;
      port = 9931;
      extraFlags = [
        "-v"
        # load generic defaults from ~/.config/llama.cpp/config.ini
        # but per-model is at
        "--models-preset"
        "${presetsFile}"
        # "${dotfilesPath}/config/llama.cpp/presets.ini"

        # is it per-provider ?
        "--mcp-servers-config"
        "${mcpJson}"
      ];

      # since we expose it via nginx
      # _outbound
      host = "127.0.0.1";
    };

    # embedding = {
    #   enable = true;
    #   createFishAbbr = true;
    #   port = 9932;
    #   package = pkgs.llama-cpp;
    #   extraFlags = [
    #     "--models-preset"
    #     "${dotfilesPath}/contrib/llama-embed.ini"
    #   ];
    #
    #   host = "127.0.0.1";
    #
    # };
  };
}
