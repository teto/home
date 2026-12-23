# stable-diffusion.cpp server (see nixos/modules/stable-diffusion.nix), web UI at
# http://sd.p7.ixeal.local, also used by open-webui for image generation/editing.
# Models go in /var/lib/stable-diffusion/models/<category>/ (teto can write there).
{
  config,
  lib,
  flakeSelf,
  ...
}:
let
  cfg = config.services.stable-diffusion;
in
{
  imports = [ flakeSelf.nixosModules.stable-diffusion ];

  services.stable-diffusion = {
    # replaced by comfy-ui
    enable = false; # cuda build through config.cudaSupport
    port = 7860;
    # reachable directly on the LAN at http://192.168.6.70:7860 (no auth, like llama-cpp)
    host = "0.0.0.0";
    openFirewall = true;
  };

  users.users.teto.extraGroups = [ cfg.group ];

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

  services.nginx.virtualHosts.sd-server = lib.mkIf config.services.stable-diffusion.enable {
    serverAliases = [
      "sd"
      "sd.${config.networking.fqdnOrHostName}"
      "sd.${config.networking.hostName}"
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
