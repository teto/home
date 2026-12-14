{ config, ... }:
{


  services.comfyui = {
    enable = true;
    listen = [ "0.0.0.0" ];
    # extraArgs =  [ "--listen" "0.0.0.0" ];

    dataDir = "/home/teto/comfyui-data";

    models = [
      {
        name = "RealESRGAN_x4plus_anime_6B.pth";
        url = "https://github.com/xinntao/Real-ESRGAN/releases/download/v0.2.2.4/RealESRGAN_x4plus_anime_6B.pth";
        hash = "sha256-+HLYN9PJDtLgUie+1xGvVnGm/RyffX6RyRGmHxVemdo=";
        installPaths = "upscale_models";
      } 
    ];

    extraPackages = ps: with ps; [ comfyui-manager ]
    ;
  };

  environment.systemPackages = [
    config.services.comfyui.package
  ];

  networking.firewall.allowedTCPPorts = [ config.services.comfyui.port ];
}
