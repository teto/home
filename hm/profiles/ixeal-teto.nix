{
  config,
  lib,
  pkgs,
  flakeSelf,
  secrets,
  ...
}:
{

  imports = [
    flakeSelf.homeModules.neovim
    flakeSelf.homeModules.tmux

    flakeSelf.homeProfiles.bash
    flakeSelf.homeProfiles.readline
    flakeSelf.homeProfiles.teto-aliases
    flakeSelf.homeProfiles.common
    flakeSelf.homeProfiles.neovim
    flakeSelf.homeProfiles.tmux
  ];

  programs.fzf = {
    enableFzfGit = true;
  };

  programs.ssh = let 
    ixeal-key-path = "/home/teto/secrets/ixeal-ssh-key";
  in {

    enable = true;
    # enable default config
    enableDefaultConfig = false;


    includes = ["/home/teto/.ssh/manual"];

    settings = {
      "*" = {};
    };


    extraConfig = ''
  # this one might be password based
  Match host=spark-windows
    User IXEAL\dev-ia
    HostName 192.168.6.71
    Port 22
    IdentityFile ${ixeal-key-path}

  # this one might be password based
  Match host=spark,spark.ixeal.local,192.168.6.71
    User teto
    HostName 192.168.6.71
    Port 12666
    IdentityFile ${ixeal-key-path}
    ControlMaster auto
    ControlPath ~/.ssh/cm-%C
    ControlPersist 30m

  Match host=spark-windows-admin
    # .ixeal.local
    # or use domain login ixeal@dev-ia
    User AdminLocal
    # User IXEAL\dev-ia
    HostName 192.168.6.71
    Port 22
    IdentityFile ${ixeal-key-path}
      '';


  };

  home.packages = [
    pkgs.systemctl-tui

    pkgs.lazydocker
    pkgs.ripgrep
    pkgs.just

    # to check the llama cache ?
    pkgs.huggingface-cli
  ];

  programs.tmux = {
    enable = true;
    statuslineAtTop = true;
  };

  home.sessionVariables = {
    IXEAL_OWI_TOKEN = secrets.ixeal.open-webui-matt-token;
  };

  programs.fish = {
    enable = true;
    shellAbbrs = {
      js = {
        # command "nh" ou bien nixos- ?
        # name = "tetos-sw";
        setCursor = true;
        expansion = ''
          nh os switch --continue-on-activation-failure ~/home -- --keep-going --override-input nixpkgs ~/nixpkgs 
            --override-input hm ~/hm #% --option builders "$TETOS_BUILDER_JEDHA" -j0 '';

      };
    };
  };

  programs.git = {
    enable = true;
    includes = [

      { path = config.xdg.configHome + "/git/manual.gitconfig"; }
    ];

    package = pkgs.gitFull; # to get send-email

    settings = {
      # user = {
      #   email = lib.mkForce "886074+teto@users.noreply.github.com";
      # };
      user = {
        # mkForce due to nova
        name = "Matthieu C.";
        email = lib.mkForce "886074+teto@users.noreply.github.com";
      };

      # https://git-scm.com/book/en/v2/Git-Tools-Credential-StoragE
      credential.helper = "store";
    };

  };

  # so it can be easily referenced from llama-bench
  # xdg.configFile."llama.cpp/config.ini".source = ./services/spark-presets.ini;

  programs.flyline.enable = true;

  programs.readline.enable = true;

  programs.neovim = {

    enableRocks = true;
    highlightOnYank = true;
    enableFzfLua = true;
    # enableBlink = true;

    # seulement pour le spark
    # initLua = ''
    #   require('init-manual')
    # '';
  };
}
