# Using https://github.com/utensils/comfyui-nix that is more usable imperatively
{
  config,
  flakeSelf,
  pkgs,
  ...
}:
# let
#   package =  flakeSelf.inputs.comfyui-nix.packages.${pkgs.stdenv.hostPlatform.system}.cuda;
# in

{

  imports = [
    flakeSelf.inputs.comfyui-nix.nixosModules.default
  ];

  services.comfyui = {
    enable = true;
    # inherit package;
    gpuSupport = "cuda";
    listenAddress = "0.0.0.0";
    enableManager = true;

    # now built-in
    # extraPackages = ps: with ps; [ comfyui-manager ]
    # ;
  };

  environment.systemPackages = [
    config.services.comfyui.package
  ];

  networking.firewall.allowedTCPPorts = [ config.services.comfyui.port ];
}
