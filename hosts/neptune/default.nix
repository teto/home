# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

#
{
  config,
  lib,
  pkgs,
  flakeSelf,
  ...
}:
{
  imports = [
    # no disko ?
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    flakeSelf.nixosProfiles.desktop
    flakeSelf.nixosProfiles.gnome
    flakeSelf.nixosProfiles.avahi
    flakeSelf.nixosProfiles.nix-daemon
    flakeSelf.nixosProfiles.openssh
    flakeSelf.nixosProfiles.universal
    flakeSelf.nixosProfiles.teto

    flakeSelf.nixosModules.default-hm
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  # boot.loader.systemd-boot.configurationLimit = 20;
  # boot.loader.systemd-boot.consoleMode = "auto"; # max / keep
  boot.loader.systemd-boot.editor = true; # security hole
  # boot.loader.systemd-boot.netbootxyz.enable = true;
  # boot.loader.efi.efiSysMountPoint = "/boot/EFI";

  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/944E-3629";
    fsType = "vfat";
  };

  networking.hostName = "neptune"; # Define your hostname.
  networking.domain = "home"; # livebox advertises .home it seems

  # Pick only one of the below networking options.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
  networking.networkmanager.enable = true; # Easiest to use and most distros use this by default.

  # This host has no WireGuard peer identity or private key configured.
  tetos.withSecrets = lib.mkForce false;
  tetos.wireguard.enable = lib.mkForce false;

  # Set your time zone.
  time.timeZone = "Europe/Paris";

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  i18n.defaultLocale = "fr_FR.UTF-8";
  i18n.supportedLocales = [
    "fr_FR.UTF-8/UTF-8"
    "en_US.UTF-8/UTF-8"
    "ja_JP.UTF-8/UTF-8"
  ];
  # console = {
  #   font = "Lat2-Terminus16";
  #   keyMap = "us";
  #   useXkbConfig = true; # use xkb.options in tty.
  # };


  programs.obs-studio = {
    enable = true;
  };

  # Enable the X11 windowing system.
  services.xserver.enable = true;

  # Configure keymap in X11
  services.xserver.xkb.layout = "fr";
  services.xserver.xkb.options = "eurosign:e,caps:escape";

  # Enable CUPS to print documents.
  services.printing = {
    enable = true;
    # browsing = false; # Specifies whether shared printers are advertised.
    drivers = [
      pkgs.gutenprint
      pkgs.gutenprintBin
      # See https://discourse.nixos.org/t/install-cups-driver-for-brother-printer/7169
      pkgs.brlaser
    ];
  };

  # Enable sound.
  # services.pulseaudio.enable = true;
  # OR
  services.pipewire = {
    enable = true;
    pulse.enable = true;
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users = {
    mama = {
      isNormalUser = true;
      uid = 1000;
      extraGroups = [
        "audio"
        "wheel"
        "ic2"
      ];


      # Enable ‘sudo’ for the user.
      packages = with pkgs; [
        tree
        btop
        systemctl-tui
      ];
    };

    teto = {
      uid = lib.mkForce 1001;
    };
  };

  home-manager.users = {
    mama = {
      imports = [
        flakeSelf.homeModules.firefox
        flakeSelf.homeProfiles.yazi
        flakeSelf.homeProfiles.teto-zsh
        flakeSelf.homeProfiles.teto-aliases
        flakeSelf.homeProfiles.bash

        flakeSelf.homeProfiles.fish
      ];
      package-sets.enableOfficePackages = true;

      programs.firefox = {
        enable = true;
        languagePacks = [
          "fr-FR"
          "jp-JP"
          "en-US"
          # 5840
        ];

        # make French the UI language (French first, English as a fallback)
        # preferences."intl.locale.requested" = "fr,en-US";
        profiles.default = {

          path = "6rmj62er.default";

          settings = {
            "intl.locale.requested" = "fr,en-US";
          };
        };

      };


      i18n = {
        # "en_US.UTF-8/UTF-8"
        glibcLocales = pkgs.glibcLocales.override {
          allLocales = true;
          locales = [
            "fr_FR.UTF-8/UTF-8"
            "en_US.UTF-8/UTF-8"
            "ja_JP.utf8"
            # ja_JP
            "ja_JP.eucjp"
            # ja_JP.ujis
            # ja_JP.utf8
          ];
        };

      };

      home.stateVersion = "26.11";

    };

    teto = {

      imports = [
        flakeSelf.homeProfiles.teto-aliases
        flakeSelf.homeProfiles.common
        flakeSelf.homeProfiles.neovim
        flakeSelf.homeProfiles.yazi

        # use teto-fish ?
        flakeSelf.homeProfiles.teto-zsh
        flakeSelf.homeProfiles.fish

        # flakeSelf.homeProfiles.teto-desktop
      ];
      package-sets.enableOfficePackages = true;
      services.mpd = {
        enable = lib.mkForce false;
        # musicDirectory = "/mnt/ext/music";

      };
      home.stateVersion = "26.11";

      programs.fish.enable = true;
    };
  };

  # xserver disappears in recent one
  services.desktopManager.gnome.enable = true;

  services.displayManager.lemurs.enable = lib.mkForce false;

  services.displayManager.autoLogin = {
    enable = true;
    user = config.users.users.mama.name;
  };

  services.gnome.games.enable = true;

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    neovim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wine
    wget
    zoom-us # for
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:
  programs.steam.enable = true;

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    # TODO configure ssh more
    settings = {
      PasswordAuthentication = false;
      # AcceptEnv = [ "NIXOS_NO_CHECK"];
    };
  };

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  nixpkgs.hostPlatform = "x86_64-linux";

  system.stateVersion = "26.05"; # Did you read the comment?

}
