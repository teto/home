{
  config,
  lib,
  pkgs,
  flakeSelf,
  ...
}:

let
  cfg = config.package-sets;

  system = pkgs.stdenv.hostPlatform.system;
  # with lib;

  inherit (lib) mkIf ignoreBroken;
in
{

  options = {
    package-sets = {

      universal = lib.mkEnableOption "basic";
      domotic = lib.mkEnableOption "domotic";
      livecoding = lib.mkEnableOption "live livecoding writing";
      fonts = lib.mkEnableOption "extra fonts";
      desktop = lib.mkEnableOption "desktop packages";
      server = lib.mkEnableOption "server packages";
      finance = lib.mkEnableOption "finance packages";

      developer = lib.mkEnableOption "Developer packages";
      jellyfin = lib.mkEnableOption "Jellyfin packages";

      music-processing = lib.mkEnableOption "Music processing, e.g. guitar recording";

      kubernetes = lib.mkEnableOption "Kubernetes packages";
      subtitleUtils = lib.mkEnableOption "Subtitle edition";

      scientificSoftware = lib.mkEnableOption "Scientific packages";

      enableOfficePackages = lib.mkEnableOption "office/heavy packages";
      enableDesktopGUIPackages = lib.mkEnableOption "Heavy desktop packages";
      # TODO convert into description
      # the kind of packages u don't want to compile
      # TODO les prendres depuis un channel avec des binaires ?
      # with flakeSelf.inputs.nixos-stable.legacyPackages.${pkgs.stdenv.hostPlatform.system};

      enableIMPackages = lib.mkEnableOption "IM packages";
      wifi = lib.mkEnableOption "wifi packages";
      bluetooth = lib.mkEnableOption "bluetooth";
      energy = lib.mkEnableOption "energy management packages";
      enableGaming = lib.mkEnableOption "Gaming packages";
      waylandPackages = lib.mkEnableOption "Wayland packages";

      llms = lib.mkEnableOption "IA/Large language model packages";
      # laptop = lib.mkEnableOption "Laptop packages (energy + wifi)";

      japanese = lib.mkEnableOption "Japanese stuff";

      jujutsu = lib.mkEnableOption "jujutsu";

    };

  };

  # this gets merged by default
  config = lib.mkMerge [
    {
      # INSTALLED whatever the config
      home.packages = with pkgs; [
        # gitFull # to get send-email
        # gnumake
        tree
        # zenith  # resources monitor
      ];
    }

    (mkIf cfg.domotic {
      home.packages = [
        (pkgs.writeShellScriptBin "hass-cli" ''
          case "''${HASS_SERVER:-}" in
            "" | *://*) ;;
            *) export HASS_SERVER="http://$HASS_SERVER" ;;
          esac

          exec ${pkgs.home-assistant-cli}/bin/hass-cli "$@"
        '')
      ];
    })
    (mkIf cfg.bluetooth {
      home.packages = [
        pkgs.bluetuith
        pkgs.bluetui
      ];
    })

    (mkIf cfg.subtitleUtils {
      home.packages = [
        # pgstosrt
        # subtitleedit # for windows
        # vobsub2srt
      ];
    })
    (mkIf cfg.jujutsu {
      home.packages =
        let
          jjui = flakeSelf.inputs.jjui.packages.${pkgs.stdenv.hostPlatform.system}.jjui;
          # jjui = pkgs.jjui;
        in
        [
          # pkgs.jujutsu; # replaced with the one from flake

          # flakeSelf.inputs.jujutsu.packages.${pkgs.stdenv.hostPlatform.system}.jujutsu
          jjui
          pkgs.blazingjj
          flakeSelf.inputs.jj-gh.packages.${system}.default

          # pkgs.gg-jj
          # pkgs.lazyjj
          # pkgs.jj-fzf
        ];
    })

    (mkIf cfg.llms {
      home.packages =
        let
          llama-custom = pkgs.llama-cpp;
        in
        [

          # pkgs.koboldcpp
          llama-custom # for llama-server and benchmarks

          # libggml.so conflicts with llama-cpp's
          # pkgs.whisper-cpp # to test with rikai.nvim and pushtotalk

          # open-webui # broken
          # sillytavern
          # python3Packages.unsloth # broken

          # pkgs.aider-chat # breaks
          # pkgs.huggingface-cli # conflicts

          # pkgs.harbor-cli # for terminal-bench tests on llms
          # often broken, keep it in project-specific stuff
          # pkgs.harbor # from my overlay , for terminal-bench tests on llms

          # a competitor of "safetensors_explorer"
          (pkgs.python3Packages.gguf.overridePythonAttrs (oa: {
            dependencies = oa.dependencies ++ oa.optional-dependencies.gui;
          }))

          pkgs.pi-coding-agent # to test as ACP provider for avante

          # pkgs.opencode # to test in avante.nvim
          # pkgs.python3Packages.vllm
          # pkgs.repomix # to upload a codebase to llm
        ];
    })

    (mkIf cfg.desktop {

      home.packages =
        let

          # for 'convert' executable. Can convert PDF too
          myImagemagick = pkgs.imagemagick.override { ghostscriptSupport = true; };
          # emmylua-ls = flakeSelf.inputs.emmylua.packages.${system}.emmylua_ls; # lua LSP written in rust
          # emmylua-check = flakeSelf.inputs.emmylua.packages.${system}.emmylua_check # lua LSP written in rust
          # inherit (pkgs)
          #   emmylua-ls
          #   emmylua-check
          #   ;

        in
        with pkgs;
        lib.filter (x: x != null)
        [
          # emmylua-ls
          # emmylua-check

          # does noctalia need this ?
          # pkgs.brightnessctl # attempt to draw a bigger cursor pointer in sway

          # pkgs.phinger-cursors # attempt to draw a bigger cursor pointer in sway

          pkgs.ffmpeg # to transcribe audio

          pkgs.acpi # for acpi -V
          pkgs.ani-cli # to watch anime

          pkgs.lrcget # to download lyrics
          pkgs.qimgv # qt image viewer
          pkgs.ristretto # gtk image viewer

          pkgs.kooha # screen recorder. Replaces peek

          # pkgs.termpdfpy # pdf in terminal , kinda broken
          # pkgs.fancy-cat  # zig pdf viewer in terminal (broken(
          (ignoreBroken pkgs.meowpdf) # rust pdf viewer in terminal

          # anki          # spaced repetition system
          # hopefully we can remove this from the environment
          # it's just that I can't setup latex correctly
          # pkgs.rofi-rbw-wayland
          pkgs.ddcutil # to control external monitor background (todo should be a nixos module ?
          pkgs.timg # to display images in terminal, to compare with imgcat ? viu ?
          myImagemagick

          # borken cos of pymupdf
          # pkgs.kcc # to convert ebooks to remarkable format

          pkgs.libva-utils

          # take the version from stable ?
          # pkgs.qutebrowser # broken keyboard driven fantastic browser
          # use luciole ?
          pkgs.nautilus # demande webkit/todo replace by nemo ?
          # mcomix # manga reader
          # pkgs.popcorntime
          pkgs.peaclock # show big clock in terminal
          # gnome.california # fails
          (ignoreBroken pkgs.vlc4)
          # TODO
          # buku # broken
          # gcalc
          # nomacs # image viewer
          # nyxt      # lisp browser
          # replace with rust-wormhole
          # requires xdmcp https://github.com/freedesktop/libXdmcp
          rmpc # rust mpd client with synced lyrics and cover display !
          pkgs.euphonica # nice looking mpd GUI
          s-search # "s" to open web search
          # smplayer # GUI around mpv
          # celluloid # GUI around mpv
          # unstable.transmission_gtk  # bittorrent client
          # vimiv # image viewer
          ytfzf # broken browse youtube
          # zathura # broken
          usbutils
          bandwhich # to monitor per app bandwidth
          desktop-file-utils # to get desktop
          # doggo # dns solver "dog"
          evince # succeed where zathura/mupdf fail
          font-manager # pretty good font manager
          adwaita-icon-theme # else nothing appears
          eog # eye of gnome = image viewer / creates a collision
          file-roller # for GUI archive handling
          hunspellDicts.fr-any
          # imv # image viewer
          lazygit # kinda like tig
          libnotify
          # (lib.ignoreBroken moc-teto) # music player
          mupdf.bin # evince does better too

          ## Alternatives to consider:
          # - gdu
          # - pdu
          # - dua
          # ncdu # to see disk usage
          dua # run with dua interactive
          dust # dust binary: rust replacement of du
          duf # better df (rust)

          # ncpamixer # pulseaudio TUI mixer
          noti # send notifications when a command finishes
          (ouch.override { enableUnfree = true; }) # to (de)compress files
          # papis # library manager
          (lib.hiPrio pass-teto) # pass with extensions, override nova's
          pavucontrol
          # pkgs.networkmanagerapplet # should
          procs # Rust replacement for 'ps'
          qiv # image viewer doesnt work on wayland, needs adjustements ?
          qtpass
          restic # to backup photos to backblaze
          # (ignoreBroken rustic) # rust client for restic. Backups should be compatible
          # rbw # Rust bitwarden unofficial client
          ripgrep
          # rofi-teto # not needed
          rsync
          seahorse # GUI to interact with gnome keyring
          sd # rust cli for search & replace
          shared-mime-info # temporary fix for nautilus to find the correct files
          sublime3
          # sysz # fzf for systemd, see systemd-tui too
          translate-shell # call with `trans`
          tray-tui # make tray menus accessible to CLI
          unzip
          viu # a console image viewer
          wireshark
          wiremix # pipewire handler
          wttrbar # for meteo
          xarchiver # to unpack/pack files
          xdg-utils
          xdg-terminal-exec # necessary for gio launch to launch terminal

          # Run xwayland-satellite. You can specify an X display to use (i.e. :12). Be sure to set the same DISPLAY
          # the package contains a systemd service
          xwayland-satellite # to launch X applications within wayland (and without a full Xwayland ?)
          yt-dlp # to download youtube videos

          # waytator # to capture screen videos

        ];

    })

    (mkIf cfg.enableOfficePackages {

      home.packages = [
        # anki          # spaced repetition system
        # hopefully we can remove this from the environment
        # it's just that I can't setup latex correctly
        pkgs.libreoffice
        # pkgs.simple-scan

        # pkgs.nautilus # demande webkit/todo replace by nemo ?
      ];

    })

    (mkIf cfg.enableIMPackages {
      home.packages = with pkgs; [
        # gnome.california # fails
        # khard # see khal.nix instead ?
        # libsecret  # to consult
        # newsboat #
        # bmm # bookmark manager
        carl # cargo cal
        # python3Packages.subliminal # to download subtitles
        immich-cli
        mujmap-dev # to sync notmuch tags across jmap
        # (lib.ignoreBroken oculante) # image viewer
        # (lib.ignoreBroken calcure)
        # signal-desktop # installe a la main
        # leafnode dovecot22 dovecot_pigeonhole fetchmail procmail
        vimiv-qt  # image viewer ?
        w3m # there are better now
        # mairix mutt msmtp lbdb contacts spamassassin
        # element-desktop # TODO this should go into nix profile install

      ];

    })

    (mkIf cfg.enableDesktopGUIPackages {
      home.packages = [
        # vlc
        # pinta # photo editing
        # element-desktop # TODO this should go into nix profile install

      ];

    })

    (mkIf cfg.wifi {
      home.packages = with pkgs; [
        wirelesstools # to get iwconfig
        iw
        wavemon
        # netui # nice UI not merged yet

        # aircrack-ng # TODO move to hacking package-set
      ];
    })

    (mkIf cfg.kubernetes {
      home.packages = [
        pkgs.k9s
        pkgs.kubectl
        pkgs.serie
      ];
    })

    (mkIf cfg.developer {
      home.packages =
        with pkgs;
        let
          # mcp-servers = [ pkgs.github-mcp-server ];

          zeal-custom = pkgs.zeal-teto;
          # anthropic agent
        in
        # mcp-servers
        [
          argbash # to generate bash parsers
          automake

          bat
          bcal # calculatrice
          # bmm # rust bookmark manager (not package yet)
          # bfs # breadth first version of ls https://github.com/tavianator/bfs
          binutils
          bubblewrap # sandboxing

          # cargo # should be project-dependant
          claude-code # anthropic agent
          curl

          # dasht # ~ zeal but in terminal
          # defalt via hm
          # difftastic # smart diffs
          dig # dns resolver
          dogedns # dns solver "dog"
          docker-credential-helpers # gives 'docker-credential-pass' for instance

          flamelens # rust
          fswatch # fileevent watcher
          fx # json reader

          gdb
          gnupg
          gpg-tui

          # gettext # for envsubst (TO NOT CONFOUND with gettext's envsubst)
          # hexyl # hexcode viewer
          jq

          # luau # lua server
          lurk # a rust strace
          lsof # to see open files

          # flakeSelf.inputs.starship-jj.packages.${system}.default # custom.jj for starship
          libossp_uuid # for the 'libuuid' executable

          # TODO pass to vim makeWrapperArgs
          # just in my branch :'(
          # git-remote-hg
          manix # nix doc, might be outdated
          net-tools # for netstat
          nix-output-monitor # 'nom'

          nix-diff
          nix-prefetch-git
          nix-prefetch-github
          nix-tree
          nix-melt
          netcat-gnu # plain 'netcat' is the bsd one
          nurl # generate nix code
          numbat # fancy calculator

          pwgen # password generator

          # editorconfig-core-c
          # for fuser, useful when can't umount a directory
          # https://unix.stackexchange.com/questions/107885/busy-device-on-umount
          # psmisc # ps -a for python ?
          rbw # rust bitwarden
          util-linux # for lsns (namespace listing)
          just
          gitFull # to get send-email
          gnumake
          sad # live replace with fzf, use like `fd | sad toto tata`
          sops # password 'manager'
          sqlitebrowser # to help debug rikai etc

          # haxe # to test neovim developement
          eza # to list files
          diff-so-fancy # todo install it via the git config instead
          gh # github client
          # git-absorb  Using jujutsu now
          git-crypt
          # git-extras
          git-recent # check recently touched branches
          gitbatch # to fetch form several repos at once
          # lab # to interact with gitlab
          gitu # like lazygit

          haskellPackages.fast-tags # generate TAGS file for vim
          hurl # http tester
          httpie # for api testing

          lazyrsync
          # there is also https://github.com/TaKO8Ki/gobang
          lazysql # SQL editor
          # harlequin # SQL python editor (broken)

          inotify-info # to debug filewatching issues, very nice
          inotify-tools # for inotify-wait notably
          moor # to be used as pager
          ncurses.dev # for infocmp
          neovide
          nix-update # nix-update <ATTR> to update a software
          nix-sweep # smarter nix-gc
          nixpkgs-review # to help review nix packages
          nvimpager
          # (ignoreBroken netwatch) # to monitor network
          # patchutils # for interdiff
          perf-tools # to interpret

          # rainfrog # database exploration

          process-compose # docker-compose - like
          # rpl # to replace strings across files
          repgrep # replace matches found by rg
          strace
          snitch # interactively watch connections
          shfmt # shell format
          tio # serial console reader
          tig
          tmux # when connecting via ssh
          trurl # used to parse url in the firefox-router executable
          universal-ctags # there are many different ctags, be careful !
          uv # to install python packages
          unar # used to view archives by yazi (now using ouch ?)
          vifm
          viu # a console image viewer

          whois
          wget
          # sttr # to process strings (base64 etc)
          zeal-custom # doc for developers
          # (ignoreBroken xan) # CLI csv helper
          # viddy # fileevent watcher
          watchman
          visidata

          # flakeSelf.inputs.rippkgs.packages.${pkgs.stdenv.hostPlatform.system}.rippkgs
          # flakeSelf.inputs.rippkgs.packages.${pkgs.stdenv.hostPlatform.system}.rippkgs-index
        ];

    })
    (mkIf cfg.scientificSoftware {
      home.packages = with pkgs; [
        bcal
        eva # calculette in a REPL
        numbat # fancy calculator, child of 'insect'
        fend # rust unit convertor
        # (ignoreBroken pcalc) # cool calc, see numbat too

        graphviz
      ];

    })

    (mkIf cfg.enableGaming {
      home.packages =
        let
          # workaroudn to be able to install yousician
          # see https://github.com/NixOS/nixpkgs/issues/410677
          my_lutris = pkgs.lutris.override {
            extraLibraries =
              pkgs: with pkgs; [
                libadwaita
                gtk4
              ];
          };
        in
        [
          # (ignoreBroken my_lutris)
        ];

    })

    (mkIf cfg.waylandPackages {
      home.packages = with pkgs; [
        grim # replace scrot/flameshot
        kanshi # autorandr-like
        kickoff # transparent launcher for wlr-root
        # fuzzel # rofi-like
        # wofi # rofi-like
        # slurp # capture tool
        # lavalauncher # TODO a tester
        # wf-recorder # (broken) for screencasts
        wl-clipboard # wl-copy / wl-paste
        wdisplays # to show
        # swaybg # to set wallpaper
        swayimg # imageviewer (f1 to see help)
        # swaynotificationcenter # replaced by noctalia
        sway-launcher-desktop # fzf-based launcher
        # waypaper # sets wallpapers
        wlprop # like xprop, determines window parameters
        # swappy # e https://github.com/jtheoof/swappy
        # https://github.com/artemsen/swaykbdd # per window keyboard layout
        # wev # event viewer https://git.sr.ht/~sircmpwn/wev/
        wl-gammactl # to control gamma
        wlr-randr # like xrandr

        # swayidle # noctalia does it
        # swayr # window selector
        swaycons # show icon on windows
        # swayhide
        # sway-easyfocus # not packaged yet
        # swayrst #  https://github.com/Nama/swayrst # not packaged yet
        # swaylock-effects # offers sexier
        # sway overview, draws layouts for each workspace: dope https://github.com/milgra/sov
        # sov

        sway-contrib.grimshot # contains "grimshot" for instance
        pkgs.sway-scratchpad

        shotman # -c region
        # tessen # handle passwords
        # wayprompt
        wev # equivalent of xev, to find the name of keys for instance
        wshowkeys
        wlogout

      ];
    })

    (mkIf cfg.fonts {
      home.packages = with pkgs; [
        # fonts
        ubuntu-classic
        inconsolata # monospace

        # gpt recommended:
        # Cica	Japanese-focused monospaced font
        pkgs.myrica # https://myrica.estable.jp/ Balanced monospace font with CJK support
        pkgs.hackgen-nf-font # HackGen Console	Great for code + Japanese
        pkgs.source-han-code-jp # Source Han Code JP	From Adobe; fixed-width variant of Source Han Sans

        # cica
        noto-fonts-cjk-sans # asiatic but double-width by default
        nerd-fonts.fira-code # otherwise no characters
        nerd-fonts.droid-sans-mono # otherwise no characters

        # corefonts # microsoft fonts  UNFREE
        font-awesome_5
        source-code-pro
        dejavu_fonts
        # Adobe Source Han Sans
        source-han-sans # sourceHanSansPackages.japanese
        fira-code-symbols # for ligatures
        # (ignoreBroken iosevka)
      ];

    })
    (mkIf cfg.energy {
      home.packages = [
        pkgs.powertop # superuseful
        pkgs.pcm
      ];

    })

    (mkIf cfg.japanese {
      home.packages =
        with pkgs;
        let
          # capable to display 2 subtitles at same time
          # like mpv but with a lsit of subtitles
          # memento-with-ocr = memento.override ({ withOcr = true; });
          # sudachi-rs # a japanese tokenizer (can have sudachidict builtins)

          sudachi-rs-full = pkgs.sudachi-rs.override {
            sudachidict = pkgs.sudachidict.override {
              dict-type = "full";
            };
          };
        in
        [
          # hakuneko # X only
          anki-miner
          clanki # SRS in cli

          # https://github.com/NixOS/nixpkgs/pull/368909
          pkgs.kakasi # convert kanjis into kanas etc
          pkgs.kanji-stroke-order-font # for memento, font that shows strike order (!!) cool when learning
          tagainijisho # japanese dict; like zkanji Qt based

          sudachi-rs-full
          # sudachidict # exists in small/medium/large

          pkgs.mokuro # generates .mokuro files with OCR-ed overlays. dope.
          # pkgs.python3Packages.manga-ocr
          # pkgs.videocr # translate hardcoded subtitles into soft subtitles
          pkgs.subminer # mpv-related mining

        ];
    })

    (mkIf cfg.music-processing {
      home.packages = [

        pkgs.ardour # works only with X
        # pkgs.guitarix # amp
        # pkgs.lmms # still doesnt support recording
      ];
    })

    (mkIf cfg.finance {
      home.packages = [
        pkgs.cointop # crypto only
        pkgs.gloomberb # bun
        # (lib.ignoreBroken pkgs.wealthfolio) # node
        # (ignoreBroken pkgs.stonks-cli)
        # pkgs.ticker # bof
        # pkgs.mop # bof2
      ];
    })

    (mkIf cfg.livecoding {
      home.packages = [
        pkgs.tsukumi
      ];
    })
    (mkIf cfg.jellyfin {

      home.packages = [

        # MUSIC ONLY
        # jellyfin-tui # nice
        # (ignoreBroken pkgs.gelly) # gtk+rust music player GUI
        # pkgs.rufin
        # pkgs.feishin # GUI
        # pkgs.jellycli # could not login :/

        # VIDEO compatible
        # - Jellyfin MPV Shim
        # (ignoreBroken pkgs.tsukimi) # gtk+rust music player GUI
        pkgs.jellyfin-desktop
        pkgs.jellyfin-mpv-shim
        # jellyhaj # not upstreamed yet
        # fladder # nice GUI
        # jftui too minimalistic
        # pkgs.jellyflix # nice
        # pkgs.plezy # nice GUI
      ];

    })
    (mkIf cfg.livecoding {

      home.packages = [

        (pkgs.ghc.withPackages (hs: [ hs.tidal ]))
        # otherwise we get rt could not load some synths from default-synths.scd, because sc3plugins are necessary and missing.
        # doesnt' compile at the moment
        # pkgs.supercollider-with-sc3-plugins
        pkgs.supercollider
      ];

    })
    (mkIf (cfg.japanese && cfg.llms) {

      home.packages = [
        pkgs.mokuro
        pkgs.python3Packages.manga-ocr
      ];

    })

  ];
}
