# stable-diffusion.cpp server: image/video generation (Qwen-Image, Z-Image, FLUX, Wan…).
# Web UI at http://sd.p7.ixeal.local (see nginx.nix), plus the APIs on the same port:
#   /sdcpp/v1/... (native), /v1/... (OpenAI-compatible), /sdapi/v1/... (A1111-compatible)
#
# Models are not downloaded by the service: drop them in the category folders of
# /var/lib/sd-server/models (diffusion_models/, text_encoders/, vae/, loras/, ...), then
# pick a recipe and "Load models" in the UI. teto is in the sd-server group to write there.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = {
    port = 7860;
    stateDir = "/var/lib/sd-server";
  };
  modelDir = "${cfg.stateDir}/models";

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
  users.users.sd-server = {
    isSystemUser = true;
    group = "sd-server";
    home = cfg.stateDir;
  };
  users.groups.sd-server = { };
  users.users.teto.extraGroups = [ "sd-server" ];

  # setgid + group-writable so files dropped by teto stay readable by the service
  systemd.tmpfiles.settings."10-sd-server" = lib.listToAttrs (
    map (dir: {
      name = "${modelDir}/${dir}";
      value.d = {
        user = "sd-server";
        group = "sd-server";
        mode = "2775";
      };
    }) ([ "" ] ++ modelCategories)
  );

  systemd.services.sd-server = {
    description = "stable-diffusion.cpp server";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];

    serviceConfig = {
      ExecStart = lib.escapeShellArgs [
        (lib.getExe' pkgs.stable-diffusion-cpp "sd-server") # cuda build through config.cudaSupport
        "--listen-ip"
        "127.0.0.1"
        "--listen-port"
        (toString cfg.port)
        "--model-dir"
        modelDir
        # the nixpkgs build has no embedded frontend
        "--serve-html-path"
        "${pkgs.sdcpp-webui}/index.html"
      ];

      User = "sd-server";
      Group = "sd-server";
      StateDirectory = "sd-server";
      StateDirectoryMode = "2775";
      WorkingDirectory = cfg.stateDir;
      UMask = "0002";

      Restart = "on-failure";
      RestartSec = 5;

      # hardening; devices stay visible for /dev/nvidia*
      NoNewPrivileges = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateTmp = true;
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectControlGroups = true;
      RestrictSUIDSGID = false; # keep the setgid bit on created directories
      ReadWritePaths = [ cfg.stateDir ];
    };
  };

  # Image generation/editing in open-webui through sd-server's OpenAI-compatible API.
  # sd-server only serves the model currently loaded (load one from its web UI first) and
  # names it "sd-cpp-local" whatever it is.
  # NB: these are open-webui "PersistentConfig" values, only read when its database has no
  # value yet; afterwards Admin Panel > Settings > Images wins.
  services.open-webui.environment =
    let
      sdApi = "http://127.0.0.1:${toString cfg.port}/v1";
    in
    {
      ENABLE_IMAGE_GENERATION = "True";
      IMAGE_GENERATION_ENGINE = "openai";
      IMAGES_OPENAI_API_BASE_URL = sdApi;
      IMAGES_OPENAI_API_KEY = "none"; # sd-server has no auth, but the key must be non-empty
      IMAGE_GENERATION_MODEL = "sd-cpp-local";
      IMAGE_SIZE = "1024x1024";

      ENABLE_IMAGE_EDIT = "True";
      IMAGE_EDIT_ENGINE = "openai";
      IMAGES_EDIT_OPENAI_API_BASE_URL = sdApi;
      IMAGES_EDIT_OPENAI_API_KEY = "none";
      IMAGE_EDIT_MODEL = "sd-cpp-local";
    };

  services.nginx.virtualHosts.sd-server = {
    serverAliases = [
      "sd"
      "sd.${config.networking.fqdnOrHostName}"
    ];
    locations."/" = {
      proxyPass = "http://127.0.0.1:${toString cfg.port}";
      proxyWebsockets = true;
      # loading models and video generations take minutes
      extraConfig = ''
        proxy_buffering off;
        proxy_read_timeout 1h;
        proxy_send_timeout 1h;
      '';
    };
  };
}
