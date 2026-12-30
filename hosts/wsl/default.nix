# NixOS running inside Windows Subsystem for Linux
# build the tarball with:
#   sudo nix run .#nixosConfigurations.wsl.config.system.build.tarballBuilder
# then on windows: wsl --install --from-file nixos.wsl
# One WSL catch: inside WSL, /proc/meminfo shows the VM's memory (about 16 GB right now), not the host's RAM.
# Once the fix is in, llama.cpp may think the GPU has less free memory than it does.
# If models stop fitting or get split onto the CPU, raise the VM's memory with memory= under [wsl2] in %UserProfile%\.wslconfig. Or revert this change and keep the cudaMemGetInfo fallback, which already works.
{
  lib,
  pkgs,
  flakeSelf,
  config,
  withSecrets,
  secrets,
  ...
}:
{
  imports = [
    flakeSelf.inputs.flyline.nixosModules.default
    flakeSelf.inputs.nixos-wsl.nixosModules.default

    flakeSelf.nixosModules.default-hm

    flakeSelf.nixosProfiles.wsl
    flakeSelf.nixosProfiles.universal
    # flakeSelf.nixosProfiles.nix-daemon
    flakeSelf.nixosProfiles.teto
    # flakeSelf.nixosProfiles.docling-serve

    ./services/llamacpp.nix
    ./services/openssh.nix
    ./nix.nix

  ];

  users.users.teto = {

    extraGroups = [
      "wireshark"
    ];

    # erase my default ssh key
    openssh.authorizedKeys.keyFiles = lib.mkForce [
      ./ixeal.pub
      # cant read if not in repo so
      # "${secretsFolder}/ssh/id_rsa.pub"
    ];

  };

  nix.settings = {
    # we limit because of the VM status
    max-jobs = 1;
    cores = 4;
  };

  networking.hostName = lib.mkDefault "wsl";
  networking.domain = null;

  # triggers a "WSL 2 init-systemd(NIXOS) WARNING usr/share/zoneinfo/Europe/ not found"
  # time.timeZone = "Europe/Paris";

  programs.flyline.enable = true;

  wsl = {
    enable = true;
    wslConf = {
      network.hostname = "hal";
      gpu = {
        enabled = true;
        appendLibPath = true;
      };
      boot = {
        # Set a command to run when a new WSL instance launches. This example starts the Docker container service.
        # bash echo "hello " ?
        # command="service docker start";
      };
    };
  };

  programs.nix-ld = {
    enable = true;
    libraries = [ config.wsl.wslLib ];
  };

  environment.systemPackages =
    with pkgs;
    let
      myNeovim = neovim.overrideAttrs {
        waylandSupport = false;
      };
    in
    [
      git
      # pkgs.huggingface-cli # hf ...
      pkgs.claude-code
      myNeovim
      systemctl-tui
      wget
      btop-cuda # for jedha
      config.services.llama-cpp.package

      # nvidia-smi lives in /usr/lib/wsl/lib, which WSL only adds to PATH for
      # sessions started via wsl.exe: expose it for SSH sessions too
      (pkgs.runCommand "wsl-nvidia-smi" { } ''
        mkdir -p $out/bin
        ln -s /usr/lib/wsl/lib/nvidia-smi $out/bin/nvidia-smi
      '')

      # vllm # broken on arm
    ];

  # cuda fixes else we get
  # ggml_cuda_init: CUDA driver version is insufficient for CUDA runtime version
  environment.sessionVariables = {
    LD_LIBRARY_PATH = [ "/usr/lib/wsl/lib" ];
  }
  // lib.optionalAttrs withSecrets {

    HF_TOKEN = secrets.HF_TOKEN;

  };

  systemd.services.llama-cpp = {
    # else
    environment.LD_LIBRARY_PATH = "/usr/lib/wsl/lib";
    serviceConfig.ProcSubset = lib.mkForce "all";
  };

  programs.wireshark.enable = true;

  home-manager.users.teto = {
    imports = [

      flakeSelf.homeProfiles.ixeal-teto

    ];
    home.stateVersion = "26.05";

  };

  # to test vllm
  virtualisation.docker = {

    enable = true;
    enableOnBoot = true;

    daemon.settings.features.cdi = true;

    # listenOptions = [
    # "0.0.0.0:80"
    # ];
    # logDriver =
    # liveRestore
  };

  # advice taken from https://github.com/nix-community/NixOS-WSL/pull/586/changes
  # to enable nvidia passtru in docker ?
  hardware.nvidia.package = config.wsl.wslLib;

  hardware.nvidia-container-toolkit = {
    enable = true;
    mount-nvidia-executables = false;
    suppressNvidiaDriverAssertion = true;
    # disable-hooks = [];
  };

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

  system.stateVersion = "26.05";
}
