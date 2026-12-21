{
  config,
  flakeSelf,
  pkgs,
  ...
}:
{

  services.comfyui = {
    enable = true;
    # localhost
    listen = [ "127.0.0.1" ];
    extraArgs = [
      # https://huggingface.co/Comfy-Org/z_image_turbo/blob/main/split_files/diffusion_models/z_image_turbo_bf16.safetensors
      "--enable-manager"
    ];

    dataDir = "/home/teto/comfyui-data";

    models = [
      {
        name = "RealESRGAN_x4plus_anime_6B.pth";
        url = "https://github.com/xinntao/Real-ESRGAN/releases/download/v0.2.2.4/RealESRGAN_x4plus_anime_6B.pth";
        hash = "sha256-+HLYN9PJDtLgUie+1xGvVnGm/RyffX6RyRGmHxVemdo=";
        installPaths = "upscale_models";
      }
    ];

    # now built-in
    extraPackages = ps: with ps; [ comfyui-manager ];
  };

  environment.systemPackages = [
    config.services.comfyui.package
  ];

  networking.firewall.allowedTCPPorts = [ config.services.comfyui.port ];
}
