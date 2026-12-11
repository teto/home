# Runs `sd-server` from stable-diffusion.cpp: image/video generation (Qwen-Image, Z-Image,
# FLUX, Wan, ...) with a web UI and three APIs on the same port:
#   /sdcpp/v1/... (native), /v1/... (OpenAI-compatible), /sdapi/v1/... (A1111-compatible)
#
# Models are not downloaded by the module: put them in the category folders of `modelDir`
# (diffusion_models/, text_encoders/, vae/, loras/, ...), then pick a recipe and
# "Load models" in the web UI. The directories are group-writable (setgid): add users to
# `group` to let them drop models there.
#
# The server keeps a single model loaded; the OpenAI API names it "sd-cpp-local".
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.stable-diffusion;

  # see "Model directories" in examples/server/README.md of stable-diffusion.cpp
  modelCategories = [
    "checkpoints"
    "diffusion_models"
    "text_encoders"
    "tokenizers"
    "vae"
    "clip_vision"
    "loras"
    "controlnet"
    "upscale_models"
    "recipes" # user recipes (*.json), override/extend the built-in ones
  ];
in
{
  options.services.stable-diffusion = {
    enable = lib.mkEnableOption "the stable-diffusion.cpp server (sd-server)";

    package = lib.mkPackageOption pkgs "stable-diffusion-cpp" {
      extraDescription = ''
        Follows `nixpkgs.config.cudaSupport`/`rocmSupport`; override it with
        e.g. `pkgs.stable-diffusion-cpp.override { vulkanSupport = true; }` for other GPUs.
      '';
    };

    webuiPackage = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      default = pkgs.sdcpp-webui or null;
      defaultText = lib.literalExpression "pkgs.sdcpp-webui or null";
      description = ''
        Package providing the web UI as `index.html`, passed via `--serve-html-path`.
        The nixpkgs build of sd-server has no embedded frontend (it needs pnpm at build
        time), so without this the server only exposes its APIs.
      '';
    };

    host = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "Address the server binds to.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 7860;
      description = "TCP port the server listens on (upstream default: 1234).";
    };

    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Open `port` in the firewall.";
    };

    stateDir = lib.mkOption {
      type = lib.types.path;
      default = "/var/lib/stable-diffusion";
      description = "State directory of the server, also its working directory.";
    };

    modelDir = lib.mkOption {
      type = lib.types.path;
      default = "${cfg.stateDir}/models";
      defaultText = lib.literalExpression ''"''${config.services.stable-diffusion.stateDir}/models"'';
      description = ''
        Model root scanned by the server, created with its category sub-directories.
        Add more roots with `extraArgs = [ "--model-dir" "/some/dir" ]` (they must be
        readable by `user`).
      '';
    };

    extraArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [
        "--offload-to-cpu"
        "--max-vram"
        "20"
      ];
      description = ''
        Extra arguments for `sd-server`, see `sd-server --help`. Model arguments
        (`--diffusion-model`, `--vae`, `--llm`...) load a model at startup.
      '';
    };

    user = lib.mkOption {
      type = lib.types.str;
      default = "stable-diffusion";
      description = "User the server runs as.";
    };

    group = lib.mkOption {
      type = lib.types.str;
      default = "stable-diffusion";
      description = "Group the server runs as; members can add models to `modelDir`.";
    };
  };

  config = lib.mkIf cfg.enable {
    users.users.${cfg.user} = {
      isSystemUser = true;
      group = cfg.group;
      home = cfg.stateDir;
    };
    users.groups.${cfg.group} = { };

    # setgid + group-writable so that files added by group members stay readable by the server
    systemd.tmpfiles.settings."10-stable-diffusion" = lib.listToAttrs (
      map
        (dir: {
          name = dir;
          value.d = {
            inherit (cfg) user group;
            mode = "2775";
          };
        })
        (
          [
            cfg.stateDir
            cfg.modelDir
          ]
          ++ map (category: "${cfg.modelDir}/${category}") modelCategories
        )
    );

    systemd.services.stable-diffusion = {
      description = "stable-diffusion.cpp server";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];

      serviceConfig = {
        ExecStart = lib.escapeShellArgs (
          [
            (lib.getExe' cfg.package "sd-server")
            "--listen-ip"
            cfg.host
            "--listen-port"
            (toString cfg.port)
            "--model-dir"
            cfg.modelDir
          ]
          ++ lib.optionals (cfg.webuiPackage != null) [
            "--serve-html-path"
            "${cfg.webuiPackage}/index.html"
          ]
          ++ cfg.extraArgs
        );

        User = cfg.user;
        Group = cfg.group;
        WorkingDirectory = cfg.stateDir;
        UMask = "0002";
        Restart = "on-failure";
        RestartSec = 5;

        # hardening; no PrivateDevices: the GPU (/dev/nvidia*, /dev/dri, /dev/kfd) must stay visible
        NoNewPrivileges = true;
        PrivateTmp = true;
        ProtectSystem = "strict";
        ProtectHome = true;
        ReadWritePaths = [
          cfg.stateDir
          cfg.modelDir
        ];
        ProtectKernelTunables = true;
        ProtectKernelModules = true;
        ProtectControlGroups = true;
        LockPersonality = true;
        RestrictAddressFamilies = [
          "AF_INET"
          "AF_INET6"
          "AF_UNIX"
          "AF_NETLINK" # some GPU runtimes enumerate devices through netlink
        ];
      };
    };

    networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ cfg.port ];
  };
}
