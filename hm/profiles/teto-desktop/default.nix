{
  flakeSelf,
  pkgs,
  lib,
  osConfig,
  # withSecrets,
  secretsFolder,
  secrets,
  dotfilesPath,
  ...
}:

let
  # inherit (lib) ignoreBroken;

  mkRemoteBuilderDesc =
    if lib ? mkRemoteBuilderDesc then
      lib.mkRemoteBuilderDesc
    else
      lib.warn "Using noop 'mkRemoteBuilderDesc' switch to 'scratch' branch" (_a: _b: "PLACEHOLDER");

  # per-host overrides passed to nixosConfToBuilderAttr
  builderOverrides = {
    # favor jedha
    jedha = {
      speedFactor = 2;
      maxJobs = 8;
    };
  };

  # TETOS_BUILDER_<HOSTNAME> for every nixos host with tetos.remoteBuilder enabled
  remoteBuilderVars =
    lib.mapAttrs'
      (
        name: nixosConf:
        lib.nameValuePair "TETOS_BUILDER_${lib.toUpper (lib.replaceStrings [ "-" ] [ "_" ] name)}" (
          mkRemoteBuilderDesc "3.0" (lib.nixosConfToBuilderAttr (builderOverrides.${name} or { }) nixosConf)
        )
      )
      (
        lib.filterAttrs (
          name: nixosConf:
          !(lib.hasSuffix "-no-secrets" name) && (nixosConf.config.tetos.remoteBuilder or false)
        ) flakeSelf.nixosConfigurations
      );

  # TODO fix
  builder_nixcommunity = mkRemoteBuilderDesc "3.0" (
    (lib.nix-builders.defaultBuilderAttrs { })
    // {
      sshUser = "teto";
      sshKey = "${secretsFolder}/ssh/nix-community-builder";
      protocol = "ssh";
      # I might need to set it ?
      publicHostKey = null; # builtins.readFile ../../../../hosts/neotokyo/host_key.pub;
      maxJobs = 3;
      speedFactor = 1.3;
      hostName = "build-box.nix-community.org";
      system = "x86_64-linux";
      # identitiesOnly yes
    }
  );
in
{
  imports = [

    flakeSelf.inputs.jj-gh.homeManagerModules.default
    flakeSelf.inputs.chroncal.homeModules.default
    flakeSelf.inputs.nix-index-database.homeModules.nix-index

    flakeSelf.homeModules.avante
    flakeSelf.homeModules.firefox
    flakeSelf.homeModules.flyline
    flakeSelf.homeModules.fzf
    flakeSelf.homeModules.kitty
    flakeSelf.homeModules.llama-cpp
    flakeSelf.homeModules.memento
    flakeSelf.homeModules.microsoft
    flakeSelf.homeModules.neovim
    flakeSelf.homeModules.nextcloud-client
    flakeSelf.homeModules.nixpkgs-monitor
    flakeSelf.homeModules.package-sets
    flakeSelf.homeModules.services-mujmap
    flakeSelf.homeModules.tig
    flakeSelf.homeModules.yazi
    flakeSelf.homeModules.yubikey
    flakeSelf.homeModules.zsh

    flakeSelf.homeProfiles.common
    flakeSelf.homeProfiles.developer
    flakeSelf.homeProfiles.mpv
    flakeSelf.homeProfiles.neovim
    flakeSelf.homeProfiles.sway
    flakeSelf.homeProfiles.sway-notification-center
    flakeSelf.homeProfiles.teto-aliases

    # flakeSelf.homeProfiles.vscode
    # TODO cleanup and remove zsh
    # flakeSelf.homeProfiles.teto-zsh
    # flakeSelf.homeProfiles.yt-dlp

    # ./programs/noctalia.nix

  ];

  # TODO restore this
  # to avoid cluttering $HOME
  # home.preferXdgDirectories = true;

  # needed for gpg-agent gnome pinentry
  # services.dbus.packages = [ pkgs.gcr ];

  # https://github.com/NixOS/nixpkgs/issues/196651
  manual.manpages.enable = true;

  home.pointerCursor = {
    enable = true;
    sway.enable = true;
    name = "Vanilla-DMZ";
    package = pkgs.vanilla-dmz;
    sway.size = 32;
  };

  home.packages =
    with pkgs;
    let
      lux-cli-teto = flakeSelf.inputs.lux.packages.${pkgs.stdenv.hostPlatform.system}.lux-cli;

      # lux-cli-teto = lux-cli;

      mistral-vibe-custom = pkgs.hello; # lib.ignoreBroken pkgs.mistral-vibe;

      kodi-teto = pkgs.kodi-tetos;
    in

    [
      flakeSelf.inputs.deploy-rs.packages.${stdenv.hostPlatform.system}.deploy-rs
      flakeSelf.inputs.nix-cache-beacon.packages.${stdenv.hostPlatform.system}.default
      flakeSelf.inputs.rikai-nvim.packages.${stdenv.hostPlatform.system}.kokoro # tts
      flakeSelf.inputs.dbdelve.packages.${stdenv.hostPlatform.system}.default # DB browser
      flakeSelf.inputs.luciole.packages.${stdenv.hostPlatform.system}.default # file browser

      pkgs.heroic # gog client

      pkgs.antigravity-acp
      pkgs.codex-acp
      docling  # to run some local tests. Can it call a remote instance ?
      goldendict-ng # dictionary

      pkgs.herdr # rust tmux-like for llms
      pkgs.polkit_gnome
      kodi-teto # to watch tv
      codex # openai agent
      codex-acp # originated from zed-industries, used in avante

      claude-agent-acp # to work with avante
      pi-acp # not merge yet

      gupnp-tools # upnp toolset, ssdp discovery

      lux-cli-teto
      pkgs.pinentry-curses
      mistral-vibe-custom

      # ffs this needs the daemon ?!
      pkgs.avahi # for avahi-browse

      # compare with nix-sweep
      pkgs.gcan # replaces nix-stray-roots ! run "gcan tui"

      # for the noctalia OCR plugin
      pkgs.grim
      pkgs.slurp
      pkgs.tesseract

      # pkgs.up # live preview of pipes
      # pkgs.peek # GIF recorder  BROKEN use kooha instead
      # pkgs.sequoia-sq # gpg rust replacement ? exe is called "sq"
      pkgs.sshfs # to download
      pkgs.alsa-utils # for alsamixer
      pkgs.lm_sensors # for `sensors` executable

      pciutils # for lspci
      timg
      ncurses.dev # for infocmp

      # josm # openstreetmap editor (java)

      # (lib.ignoreBroken jellyfin-tui)
      gh-dash
      pi-coding-agent # to test as ACP provider for avante
      # bottles  # to install games
      mdcat # markdown viewer
      mcat # universal viewer
      mitmproxy # help catch http traffic
      notmuch # needed

      neovim-dbg # when neovim crashes, launch "nvim-debug" to debug

      ffsubsync # to sync subtitles
      # TODO provide debug package under different executable "nvim-debug"

      # qalc --exrates '100 EUR to CHF' to update rates from net
      libqalculate
      # panvimdoc # to generate vim doc from README, for instance in gp.nvim
      pciutils # for lspci

      # slidev-cli # text-based slides generate via npm nice prez
      # only for matt ?
      # pass-perso

      # flakeSelf.inputs.pinix.packages.${pkgs.stdenv.hostPlatform.system}.default
      # poppler for pdf preview

      # kaggle # kaggle interface
      # python3Packages.kaggle

      sonic-pi # for live music coding
      stow # tool to create symlinks
      systemctl-tui-unstable
      timr-tui # rust clock

      # cups-pk-helper # to add printer through gnome control center
      pkgs.lm_sensors # to see CPU temperature (command 'sensors')
      pkgs.vlc # to see it in popcorn
      # pkgs.vlc4 # has better upnp support 

      # tarts # fun TUI screensaver, cmatrix-like
      pkgs.streamlink # to pipe streams into mpv/vlc

      yamaha-cli
      # flakeSelf.inputs.git-repo-manager.packages.${pkgs.stdenv.hostPlatform.system}.git-repo-manager

      pkgs.nmap # network scanner
    ];

  home.shell = {

    enableBashIntegration = true;
    enableZshIntegration = true;
    enableFishIntegration = true;
  };

  home.shellAliases = {
    v = "nvim";
    # use nix-sweep instead ?
    # add --remote-build if you meet signature issues

    # lg = "lazygit";
    y = "yazi";
    yr = "yazi ./result";

    # js = "just -g switch";
    j = "just";
    jg = "just -g ";

    n = "nix develop";

    n1 = ''nix develop --option builders "$TETOS_BUILDER_NIXCOMMUNITY" -j0'';
    n2 = ''nix develop --option builders "$TETOS_1" -j0'';
    nr1 = ''nix run --option builders "$TETOS_BUILDER_NIXCOMMUNITY" -j0'';
    nr2 = ''nix run --option builders "$TETOS_1" -j0'';

    # trans aliases{{{
    fren = "trans -from fr -to en ";
    enfr = "trans -from en -to fr ";
    jpfr = "trans -from ja -to fr ";
    frjp = "trans -from fr -to ja ";
    jpen = "trans -from ja -to en ";
    enjp = "trans -from en -to ja ";
    # }}}
  };

  home.sessionVariables = {
    # VIBE_HOME = "${config.xdg.configHome}/vibe";
    # might be a hack
    PASSWORD_STORE_ENABLE_EXTENSIONS = "true"; # it must be "true" and nothing else !
    PASSWORD_STORE_EXTENSIONS_DIR = "${dotfilesPath}/contrib/pass-extensions";

    # TODO set it globally ?
    CDPATH = "$HOME/plugins";

    # it's a pain with git/update config
    # removed args because for instance systemctl-tui doesn't accept args
    # --style=numbers
    PAGER = "bat";

    # or bat
    MANPAGER = "moor";
    # MANPAGER = "less -R -i --use-color -Dd+M -Du+C";
    # MANROFFOPT = "-c";
  }
  // lib.optionalAttrs osConfig.tetos.withSecrets {

    TETOS_BUILDER_NIXCOMMUNITY = builder_nixcommunity;
    inherit (secrets)
      TAVILY_API_KEY
      FIRECRAWL_API_KEY
      CONFIDENT_AI_API_KEY
      SOFYA_API_KEY
      ;
  }
  // lib.optionalAttrs osConfig.tetos.withSecrets remoteBuilderVars;

  # tetos.enableYubikey = true;

  home.sessionSearchVariables = {

    PATH = [
      "$HOME/.cargo/bin"
      # "$HOME/.cache/npm-packages/bin"
      "${dotfilesPath}/rofi-scripts"
    ];
  };

  # home.file.".local/share/vicinae/scripts".source =
  #   config.lib.file.mkOutOfStoreSymlink "${dotfilesPath}/contrib/vicinae";

  package-sets = {
    desktop = true;
    energy = true;
    scientificSoftware = true;
    fonts = true;

    domotic = true;
    enableOfficePackages = true;
    kubernetes = true;
    developer = true;
    enableIMPackages = true;
    jujutsu = true;
    waylandPackages = true;
  };

  home.language = {
    # monetary =
    # measurement =
    # numeric =
    # paper =
    base = "fr_FR.utf8";
    time = "fr_FR.utf8";
  };
}
