{
  flakeSelf,
  # modulesPath,
  withSecrets,
  config,
  lib,
  pkgs,
  ...
}:
let
  haumea = flakeSelf.inputs.haumea;

  # NOT READY YET
  # autoloadedHmModule =
  #   { pkgs, ... }@args:
  #   haumea.lib.load {
  #     src = lib.fileset.toSource {
  #       root = ./home-manager/users/teto;
  #       fileset = ./home-manager/users/teto;
  #     };
  #
  #     inputs = args // {
  #       # inputs = flakeSelf.inputs;
  #     };
  #     transformer = [
  #       haumea.lib.transformers.liftDefault
  #       (haumea.lib.transformers.hoistLists "_imports" "imports")
  #     ];
  #   };

  autoloadedNixosModule =
    { pkgs, ... }@args:
    haumea.lib.load {
      src = lib.fileset.toSource {
        root = ./.;
        fileset = lib.fileset.difference ./. (
          lib.fileset.unions [
            ./default.nix
            ./home-manager
          ]
        );
      };

      inputs = args // {
      };
      transformer = [
        haumea.lib.transformers.liftDefault
        (haumea.lib.transformers.hoistLists "_imports" "imports")
      ];
    };

in
{
  imports = [
    autoloadedNixosModule # loaded by haumea
    ./_boot.nix

    # use nixpkgs
    # flakeSelf.inputs.harmonia.nixosModules.harmonia
    flakeSelf.nixosProfiles.greetd
    flakeSelf.nixosProfiles.desktop
    flakeSelf.nixosProfiles.nix-daemon
    flakeSelf.nixosProfiles.gnome
    flakeSelf.nixosProfiles.nix-ld # for avante
    flakeSelf.nixosProfiles.wyoming

    flakeSelf.nixosProfiles.steam
    flakeSelf.nixosProfiles.universal
    flakeSelf.nixosProfiles.experimental

    # flakeSelf.nixosProfiles.pixiecore
    # flakeSelf.nixosProfiles.podman
    # flakeSelf.nixosProfiles.opensnitch
  ]
  ++ lib.optionals withSecrets [
    # TODO restore
    # ./teto/restic.nix

  ];

  home-manager.users = {
    teto = {
      # TODO it should load the whole folder
      imports = [
        ./home-manager/users/teto/default.nix
        # autoloadedHmModule # TODO fix
      ];
    };
  };

  # Upmpdcli's local-library server needs both discovery and HTTP access.
  networking.firewall = lib.mkIf config.services.upmpdcli.enable {
    allowedUDPPorts = [ 1900 ];
    allowedTCPPorts = with config.services.upmpdcli.configuration; [
      upnpport
      uprclport
    ];
  };

  systemd.services.upmpdcli = lib.mkIf config.services.upmpdcli.enable {
    # The library plugin launches recollindex; OpenHome uses Python and OpenSSL.
    path = [
      pkgs.recoll
      pkgs.python3
      pkgs.openssl
      pkgs.diffutils
    ];
    unitConfig.RequiresMountsFor = [ config.services.upmpdcli.configuration.uprclmediadirs ];
  };

  boot =
    let
      kernelPkgs = pkgs.linuxKernel.packages.linux_7_3;
    in
    {
      consoleLogLevel = 6;
      kernelPackages = kernelPkgs;
      blacklistedKernelModules = [
        "nouveau"
        # The in-tree r8169 driver supports the RTL8125.  Do not let the
        # out-of-tree r8125 module compete for the same PCI device.
        "r8125"
      ];
      # The MT7922 is prone to losing its link after entering PCIe ASPM even
      # though NetworkManager-level Wi-Fi power saving is disabled.
      extraModprobeConfig = ''
        options mt7921e disable_aspm=1
      '';

      # Ensure initrd has resume support
      # initrd.luks.devices."crypted".allowDiscards = true;

      # necessary for qemu  to prevent
      # NOTE: this doesn't change the size of /run/user see https://nixos.org/nix-dev/2015-July/017657.html
      runSize = "10g";
      resumeDevice = "/dev/nvme0n1p1"; # resumeDevice = "/dev/disk/by-uuid/febbd1a4-c36a-489d-ab5c-b4e9281ab892";

      # it apparently still is quite an important thing to have
      devSize = "5g";
      loader = {
        systemd-boot.enable = false;
        # systemd-boot.editor = true; # allow to edit command line
        # systemd-boot.consoldeMode = "auto";

        # efi.canTouchEfiVariables = true;
        # defaults to /boot
        efi.efiSysMountPoint = "/boot";
        #    systemd-boot.enable = true;
        # efi.efiSysMountPoint
        #    timeout = 5;
        #    # just to generate the entry used by ubuntu's grub
        grub = {
          enable = true;
          efiSupport = true;
          # If you turn this feature on, GRUB will install itself in a special location within efiSysMountPoint (namely EFI/boot/boot$arch.efi) which the firmwares are hardcoded to try first, regardless of NVRAM EFI variables.
          efiInstallAsRemovable = true;
          #
          useOSProber = true;

          # install to none, we just need the generated config
          # for ubuntu grub to discover
          # boot.loader.grub.device has to be set to nodev 465, otherwise the grub installer will assume it has to install the Legacy (MBR) bits too. When doing so, it will either embed itself into
          # device = "/dev/nvme0n1p3";
          devices = [ "nodev" ];
        };
      };

      # hide messages !
      kernelParams = [
        #  Some built-in drivers—not compiled as loadable modules—require kernel command-line parameters instead:

        # used with resumeDevice. computed by filefrag -v /fucking_swap
        # "resume_offset=692224"
        "resume_offset=55296"

        # "earlycon=ttyS0"
        # "console=ttyS0"
        # NECESSARY !! https://discourse.nixos.org/t/browsers-unbearably-slow-after-update/9414/30
        # "intel_pstate=active"

        # see https://forums.developer.nvidia.com/t/unusable-linux-text-console-with-nvidia-drm-modeset-1-or-if-nvidia-persistenced-is-loaded/184428/14
        "no-scroll"
        # fsck.mode=skip
      ];

      kernelModules = [
        "af_key" # for ipsec/vpn support
        "kvm"

        # https://discourse.nixos.org/t/ddcci-kernel-driver/22186/3
        # hopefully set by ddcontrol module now ?
        # "i2c-dev"
        # "ddcci_backlight" # to control external monitors brightness
      ];

      kernel.sysctl = {

        # max_user_instances limits (roughly) how many applications can watch files (per user);
        # max_user_watches limits how many filesystem items can be watched, in total across all applications (per user);
        # max_queued_events limits how many filesystem events will be held in the kernel queue if the application does not read them;

        # to avoid "Bad file descriptor" and "Too many open files" situations
        "fs.inotify.max_user_watches" = lib.mkForce 1000000;
        "fs.inotify.max_user_instances" = 600;
        # "fs.inotify.max_queued_events" = ;

        # to not provoke the kernel into crashing
        # "net.ipv4.tcp_timestamps" = 0;
        # "net.ipv4.ipv4.ip_forward" = 1;
        # "net.ipv4.tcp_keepalive_time" = 60;
        # "net.core.rmem_max" = 4194304;
        # "net.core.wmem_max" = 1048576;
      };

    };

  swapDevices = [
    {
      device = "/fucking_swap";
      size = 48000; # in MB
    }
  ];

  # system.replaceRuntimeDependencies
  #     List of packages to override without doing a full rebuild. The original derivation and replacement derivation must have the same name length, and ideally should have close-to-identical directory layout.

  powerManagement = {
    enable = true;
    powertop = {
      enable = false;
      #       modprobe cpufreq_stats failed
      # Cannot load from file /var/cache/powertop/saved_results.powertop
      postStart = ''
        echo 'on' > '/sys/bus/usb/devices/1-5.4/power/control';
        echo 'on' > '/sys/bus/usb/devices/1-6/power/control';
        echo 'on' > '/sys/bus/usb/devices/1-9/power/control';
        echo 'on' > '/sys/bus/usb/devices/1-6/power/control';
        echo 'enabled' > '/sys/class/net/wlp10s0/device/power/wakeup';
      '';
    };
  };

  # to test bitwig
  xdg.portal.enable = true;
  services.flatpak.enable = true;

  environment.systemPackages = [ config.services.hickory-dns.package ];

  # $out here is the profile generation
  # system.systemBuilderCommands = ''
  #   ln -s ${config.boot.kernelPackages.kernel.dev}/vmlinux $out/vmlinux
  # '';

  # TODO passer a 26.05
  system.stateVersion = "26.05";
}
