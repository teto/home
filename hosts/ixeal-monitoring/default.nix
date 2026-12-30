# Monitoring server: same base as ixeal-p7, without the AI services
# (llama.cpp, open-webui, docling, comfyui, sd-server, mariadb-mcp) nor the NVIDIA/docker setup.
# It hosts the observability stack (OTLP collector, Prometheus, Loki, Tempo, Grafana),
# Uptime Kuma and Gatus.
{
  pkgs,
  flakeSelf,
  secrets,
  lib,
  withSecrets,
  ...
}:
{
  imports = [
    flakeSelf.inputs.flyline.nixosModules.default

    flakeSelf.nixosModules.default-hm

    flakeSelf.nixosProfiles.universal
    flakeSelf.nixosProfiles.nix-daemon
    flakeSelf.nixosProfiles.teto
    flakeSelf.nixosModules.tetos # to generate ssh config

    ./services/grafana.nix
    ./services/otlp.nix
    ./services/backup-server.nix
    ./services/smtp.nix
    ./services/openssh.nix
    ./services/nginx.nix
    ./services/uptime-kuma.nix
    ./services/gatus.nix
    ./services/llama-cpp.nix
    ../wsl/services/openssh.nix

    ./hardware-configuration.nix
  ];

  boot.kernelPackages = pkgs.linuxPackages_latest;

  security.pki.certificates = lib.optionals withSecrets [ secrets.ixeal.caCert ];


  tetos = {
    withSecrets = true;
  };


  networking = {
    defaultGateway = {
      address = "192.168.6.1";
      interface = "eth0";
    };
    nameservers = [ "192.168.6.60" ];
    interfaces = {

    eth0 = {
      useDHCP = false;
      ipv4.addresses = [
        {
          address = "192.168.6.73";
          prefixLength = 24;
        }
      ];
    };

    };
  };


  programs.flyline.enable = true;

  environment.systemPackages = with pkgs; [
    git
    pkgs.claude-code
    (neovim.overrideAttrs { waylandSupport = false; })
    systemctl-tui
    wget
    btop
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "monitoring";
  networking.domain = "ixeal.local"; # used by nginx server names: grafana.monitoring.ixeal.local, ...

  networking.networkmanager.enable = false;

  # Set your time zone.
  time.timeZone = "Europe/Paris";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "fr_FR.UTF-8";
    LC_IDENTIFICATION = "fr_FR.UTF-8";
    LC_MEASUREMENT = "fr_FR.UTF-8";
    LC_MONETARY = "fr_FR.UTF-8";
    LC_NAME = "fr_FR.UTF-8";
    LC_NUMERIC = "fr_FR.UTF-8";
    LC_PAPER = "fr_FR.UTF-8";
    LC_TELEPHONE = "fr_FR.UTF-8";
    LC_TIME = "fr_FR.UTF-8";
  };

  services.printing.enable = false;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.teto = {
    isNormalUser = true;
    description = "ixeal";
    extraGroups = [
      "wheel"
      "wireshark"
    ];
  };

  users.users.jim = {
    isNormalUser = true;
    openssh.authorizedKeys.keyFiles = [ ../../data/ssh/jim.pub ];
  };

  programs.wireshark.enable = true;

  # to speed up deployments. Can be removed afterwards
  security.sudo.wheelNeedsPassword = false;
  security.pam.sshAgentAuth.enable = true;

  programs.firefox.enable = false;

  home-manager.users.teto = {
    imports = [
      flakeSelf.homeProfiles.ixeal-teto
    ];
    home.stateVersion = "26.11";
  };

  services.openssh.enable = true;

  # Set it to the NixOS release used for the installation, and never change it afterwards.
  system.stateVersion = "26.11";
}
