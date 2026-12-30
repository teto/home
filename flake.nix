#+title: NixOS System Configuration
#+author: teto
#+options: toc:nil num:nil

#+BEGIN_SRC nix
{
  description = "Un petit aperçu de l'enfer";

  inputs = {

    nix-flatpak.url = "github:gmodena/nix-flatpak";

    noctalia-plugin-types.url = "https://raw.githubusercontent.com/noctalia-dev/official-plugins/main/noctalia.d.luau";
    noctalia-plugin-types.flake = false;

    docling-serve.url = "github:docling-project/docling-serve";
    docling-serve.flake = false;

    # static site served by p7
    # https://github.com/doclang-project/viewer/pull/62
    # doclang-viewer.url = "github:doclang-project/viewer?ref=pull/62/head";
    doclang-viewer.url = "github:teto/viewer?ref=teto/support-collapsing-panels";
    doclang-viewer.flake = false;

    # numtide:nix-eval-jobs-2.36
    nixbot.url = "github:Mic92/nixbot?ref=pull/334/head";
    nixbot.inputs.nixpkgs.follows = "nixpkgs";

    chroncal = {
      url = "github:DouglasdeMoura/chroncal";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    direnv-instant = {
      url = "github:Mic92/direnv-instant";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # emmylua = {
    #   url = "github:EmmyLuaLs/emmylua-analyzer-rust";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    # i dont use it
    # furigana-url = {
    #   url = "https://github.com/Doublevil/JmdictFurigana/releases/download/2.3.1%2B2024-11-25/JmdictFurigana.json.tar.gz";
    #   flake = false;
    # };

    # harmonia = {
    #   url = "github:nix-community/harmonia";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    jellyhaj.url = "github:owo-uwu-nyaa/jellyhaj";

    # not used
    # memento-kanjidict = {
    #   url = "https://github.com/themoeway/jmdict-yomitan/releases/latest/download/JMdict_french.zip";
    #   flake = false;
    # };

    nixos-anywhere = {
      url = "github:nix-community/nixos-anywhere";
      # url = "github:teto/nixos-anywhere?ref=teto/keep-tempDir";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    luals-busted-addon = {
      url = "github:LuaCATS/busted";
      flake = false;
    };

    luals-luassert-addon = {
      url = "github:LuaCATS/luassert";
      flake = false;
    };

    avante-nvim = {
      # url = "github:avante-corp/avante.nvim";
      url = "github:teto/avante.nvim?ref=teto/fold-thinking-block";
      # url = "path:/home/teto/plugins/avante2";
      # flake = false;
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # blink-cmp = {
    #   url = "github:Saghen/blink.cmp";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    # there are several comfyui flakes
    # this
    # resout https://github.com/Comfy-Org/ComfyUI/issues/17198
    # via https://github.com/Comfy-Org/ComfyUI/pull/17199
    # comfyui-nix.url =  "github:teto/comfyui-nix?ref=teto/fix-memory_efficient_attention_forward";

    comfyui-fork.url = "github:teto/ComfyUI?ref=pr-17199";
    comfyui-fork.flake = false;

    comfyui-nix = {
      url = "github:utensils/comfyui-nix";
      inputs.comfyui-nix.inputs.comfyui.follows = "comfyui-fork";
    };

    deploy-rs = {
      url = "github:serokell/deploy-rs";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # bash plugin to replace readline
    flyline = {
      url = "github:HalFrgrd/flyline?ref=pull/974/head";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # firefox2nix.url = "git+https://git.sr.ht/~rycee/mozilla-addons-to-nix";

    flake-utils.url = "github:numtide/flake-utils";
    # numtide/llm-agents.nix

    # git-repo-manager = {
    #   url = "github:hakoerber/git-repo-manager";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    haumea = {
      url = "github:nix-community/haumea";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hm = {
      url = "github:teto/home-manager/scratch";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    jjui = {
      url = "github:idursun/jjui";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    luciole = {
      url = "github:noctalia-dev/luciole";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    dbdelve = {
      url = "github:ShayanAbbas1/dbdelve";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    jujutsu = {
      url = "github:jj-vcs/jj";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # authentik-nix.url = "github:nix-community/authentik-nix";
    # authentik-nix.inputs.nixpkgs.follows = "nixpkgs";

    nix-cache-beacon.url = "github:adisbladis/nix-cache-beacon";
    nix-cache-beacon.inputs.nixpkgs.follows = "nixpkgs";

    lux = {
      url = "github:nvim-neorocks/lux";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # mcp-hub = {
    #   url = "github:ravitemer/mcp-hub";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    llama-cpp = {
      # url = "github:ggml-org/llama.cpp";
      # url = "github:teto/llama.cpp?ref=teto/fish-completion";
      url = "github:teto/llama.cpp?ref=teto/add-manpages";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # mptcp-flake.url = "github:teto/mptcp-flake/fix-flake";
    mujmap = {
      # url = "github:elizagamedev/mujmap";
      # url = "github:Lyndeno/mujmap";
      url = "github:ntrocado/mujmap";
      # url = "github:spencerjackson/mujmap?ref=feature-pushLocalMail";
      # inputs.nixpkgs.follows = "nixpkgs"; # breaks build
    };

    memento-dev = {
      url = "github:ripose-jp/Memento";
      flake = false;
    };

    neovim-nightly-overlay = {
      url = "github:nix-community/neovim-nightly-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
      # inputs.neovim-src.follows = "neovim-src";
    };

    neovim-src = {
      url = "github:neovim/neovim";
      flake = false;
    };

    # todo update for ci ?
    nixpkgs = {
      url = "github:teto/nixpkgs?ref=teto/unstable";
      # url = "/home/teto/nixpkgs";
    };

    nix = {
      url = "github:NixOS/nix";
      # url = "github:teto/nix?ref=teto/remove-assert-outputsSubstitutionTried";
    };
    # https://github.com/DeterminateSystems/nix-src/pull/217
    # flake-schemas.url = "github:DeterminateSystems/flake-schemas";
    # nix-schemas.url = "github:DeterminateSystems/nix-src/flake-schemas";

    nh = {
      url = "github:nix-community/nh";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    noctalia = {
      # url = "github:noctalia-dev/noctalia";
      url = "github:teto/noctalia?ref=teto/copy-notif";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    jj-gh = {
      url = "github:mrjones2014/jj-gh";
      # inputs.nixpkgs.follows = "nixpkgs";
    };

    rocks-nvim = {
      url = "github:nvim-neorocks/rocks.nvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mokuro = {
      url = "github:teto/mokuro";
      flake = false;
    };

    nixos-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    nixos-stable.url = "github:nixos/nixpkgs/nixos-26.11";

    nix-update = {
      url = "github:Mic92/nix-update";
      inputs.nixpkgs.follows = "nixpkgs"; # breaks build
    };

    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # c8296214151883ce27036be74d22d04953418cf4
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nur.url = "github:nix-community/NUR";

    pimsync-src = {
      # "sourcehut:"
      url = "git+https://git.sr.ht/~whynothugo/pimsync";
      flake = false;
    };

    # pinix = {
    #   url = "github:remi-dupre/pinix";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    # purebred = {
    #   url = "github:purebred-mua/purebred";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    rikai-nvim = {
      url = "github:teto/rikai.nvim";
      # url = "/home/teto/plugins/rikai.nvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      # url = "github:Mic92/sops-nix?ref=pull/984/head";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # stylix = {
    #   url = "github:nix-community/stylix";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    #
    transgression-tui = {
      url = "github:PanAeon/transg-tui";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixflix = {
      url = "github:kiriwalawren/nixflix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    vicinae = {
      url = "github:vicinaehq/vicinae";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.systems.url = "github:nix-systems/default-linux";
    };

    vicinae-extensions = {
      url = "github:vicinaehq/extensions";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # doesn't work, hypridle seems better fitted ?
    # wayland-pipewire-idle-inhibit = {
    #   url = "github:rafaelrc7/wayland-pipewire-idle-inhibit";
    #   # inputs.nixpkgs.follows = "nixpkgs";
    # };

    yazi = {
      url = "github:sxyazi/yazi";
      # inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      treefmt-nix,
      deploy-rs,
      haumea,
      ...
    }:
    let
      # lib = lib.extend (_: _: self.inputs.hm.lib // builtins.trace "${lib.neovim.toto}" lib);

      rawLib = self.inputs.nixpkgs.lib;
      pureLib = import ./tetos/lib/pure.nix {
        lib = rawLib;
      };

      # mkLib = nixpkgs:
      #   nixpkgs.lib.extend
      #   (final: prev: (import ./tetos/lib final) // hm.lib);
      #
      # lib = (mkLib nixpkgs);
      lib = nixpkgs.lib.extend (final: prev: tetosLib // self.inputs.hm.lib);

      # hack for now to get mkNixosSystem
      tetosLib = import ./tetos/lib/default.nix {
        pkgs = self.inputs.nixpkgs;
        inherit dotfilesPath secretsFolder secrets;
        flakeSelf = self;
        lib = nixpkgs.lib;
      };

      # tetosLib = self.nixosConfigurations.tatooine.pkgs.lib;

      # rawLib = tetosLib;
      # pureLib = tetosLib;

      # extended hm-lib Lib
      # tetosLib = self.inputs.nixpkgs.lib.extend (
      #   prev: final:
      #   self.inputs.hm.lib
      #   // (import ./tetos/lib {
      #     # or final ?
      #     pkgs = final;
      #     inherit dotfilesPath secretsFolder secrets;
      #     flakeSelf = self;
      #     lib = prev;
      #   })
      # );

      dotfilesPath = "/home/teto/home";
      secretsFolder = "/home/teto/home/secrets";

      secrets = import ./nixpkgs/secrets.nix;

      # loads packages in by-name/
      byNamePkgsOverlay = import "${nixpkgs}/pkgs/top-level/by-name-overlay.nix" ./by-name;

      # loads packages in pkgs/
      # autoloadedPkgsOverlay =
      #   final: _prev:
      #   nixpkgs.legacyPackages.${system}.lib.packagesFromDirectoryRecursive {
      #     # inherit (self) callPackage;
      #     # callPackage = callPackage
      #     # TODO could be renamed to self ?
      #     # nixpkgs.legacyPackages.${system}
      #     callPackage = final.newScope { flakeSelf = self; };
      #     directory = ./pkgs;
      #   };

    in
    flake-utils.lib.eachSystem [ "aarch64-linux" "x86_64-linux" ] (
      system:
      let
        # todo rename to unstablePkgs
        unstablePkgs = self.inputs.nixos-unstable.legacyPackages.${system};

        tetosPkgs = self.nixosConfigurations.tatooine.pkgs;
      in
      {

        # todo create a bootstrap devShell
        # https://github.com/numtide/blueprint/blob/0ed984d51a3031065925ab08812a5434f40b93d4/lib/default.nix#L547
        devShells =
          let
            # Load all devShells from the devShells/ directory
            devShellFiles = builtins.attrNames (
              rawLib.filterAttrs (n: _: rawLib.hasSuffix ".nix" n) (builtins.readDir ./devShells)
            );

            # Function to load and combine devShells
            loadDevShells = rawLib.genAttrs' devShellFiles (
              file:
              let
                path = rawLib.traceValFn (x: file) ./devShells/${file};
                shell = unstablePkgs.callPackage path (
                  { }
                  // rawLib.optionalAttrs (file == "devShell.nix") {
                    inherit secrets self;
                  }
                );
              in
              {
                # lib.traceVal
                name = builtins.replaceStrings [ ".nix" ] [ "" ] file;
                value = shell;
              }
            );
          in

          loadDevShells
          // {
            default = tetosPkgs.callPackage ./devShells/devShell.nix {
              inherit secrets self;
            };

            # TOdO restore need overlay
            # inherit (unstablePkgs)
            #   nhs912
            # ;
          };

        formatter =
          let
            # Eval the treefmt modules from ./treefmt.nix
            treefmtEval = treefmt-nix.lib.evalModule tetosPkgs ./tetos/treefmt.nix;
          in
          treefmtEval.config.build.wrapper;

        legacyPackages = tetosPkgs;

        packages =
          # let
          #   tetosPkgs = self.nixosConfigurations.tatooine.pkgs;
          # in
          self.inputs.neovim-nightly-overlay.packages.${system}
          # strip of
          // (removeAttrs (byNamePkgsOverlay tetosPkgs { }) [ "_internalCallByNamePackageFile" ])
          // {
            /*
              my own nvim with
              I need to get the finalPackage generated by home-manager for my desktop
            */

            # generates a infinite trace right now
            # nvim =
            #   self.nixosConfigurations.tatooine.config.home-manager.users.teto.programs.neovim.finalPackage;

            inherit (self.inputs.jujutsu.packages.${system}) jujutsu;

            inherit (tetosPkgs)
              memento-whisper
              #   # sway-scratchpad
              termscp-matt
              ;

            # # tetosPkgs.neovim-unwrapped;
            # neovim-unwrapped =
            #   # "neovim-debug" / "neovim-developer"
            #   self.inputs.neovim-nightly-overlay.packages."${system}".neovim.override {
            #     # we want to take the luajit with our overlay of lua packages
            #     luajit = tetosPkgs.luajit;
            #   };

            inherit (tetosPkgs)
              nhs912
              ;

          };

        # TODO run evals and treefmt checks
        # used by nixbot
        # https://github.com/nix-community/nixos-images/blob/56b52791312edeade1e6bd853ce56c778f363d50/flake.nix#L53
        checks =
          let
          in
          {
            # formatting = treefmtEval.${tetosPkgs.system}.config.build.check self;

            # not a derivation
            # formatting = treefmtEval.config.build.check self;
          };

      }
    )
    // {
      # those help debug in repl
      inherit (self) inputs;
      # inherit tetosPkgs;

      # TODO import from hosts/ via pureLib.importFiles
      # autoload from hosts
      # todo map over the attributes to regenerate them without secrets
      # adjust the hostnames accordingly ?
      nixosConfigurations =
        let
          disableSecrets =
            name: val:
            rawLib.nameValuePair "${name}-no-secrets" (
              val.extendModules {
                modules = [
                  {
                    config.tetos.withSecrets = rawLib.mkForce false;
                  }
                ];
                specialArgs = {
                  withSecrets = false;
                };
              }
            );

          nixosConfigs =
            let
              nixosConfigs' = pureLib.importDirectories ./hosts (
                # dirname => hostname
                hostname: val:
                rawLib.nameValuePair hostname (
                  let
                    # or ixeal-spark
                    # hostname est le nom du dossier dans hosts/
                    enableCuda =
                      hostname == "jedha" || hostname == "wsl" || hostname == "ixeal-p7" || hostname == "ixeal-spark";
                  in
                  pureLib.mkNixosSystem {
                    inherit lib;
                    # lib = tetosLib;
                    inherit hostname;
                    cudaSupport = builtins.traceVerbose "Enabling cuda for ${hostname} ? ${toString enableCuda}" enableCuda;

                    # ideally we would return both versions
                    withSecrets = true;
                    modules = [
                      self.inputs.sops-nix.nixosModules.sops
                      self.inputs.hm.nixosModules.home-manager

                      # own module
                      self.nixosModules.tetos

                      (./hosts + "/${hostname}")
                    ];

                    overlays = (rawLib.attrValues self.overlays) ++ [
                      (final: prev: rec {
                        # expose it for byNamePkgsOverlay
                        inherit treefmt-nix;
                        # for pimsync-dev to see flakeSelf
                        flakeSelf = self;

                        tetosLib = lib;
                        # how to extend lib
                        # https://notashelf.dev/posts/extended-nixpkgs-lib#extending-nixpkgslib
                        # define tetosLib
                        lib = prev.lib.extend (
                          prevLib: finalLib:
                          self.inputs.hm.lib
                          // (import ./tetos/lib {
                            # or final ?
                            pkgs = final;
                            inherit dotfilesPath secretsFolder secrets;
                            flakeSelf = self;
                            lib = prevLib;
                          })
                        );

                      })
                      byNamePkgsOverlay
                    ];

                    # encode it in name or
                    specialArgs = {
                      # lib should be overriden there
                      inherit dotfilesPath secretsFolder;
                      flakeSelf = self;
                      withSecrets = true;
                      inherit
                        secrets
                        hostname
                        ;
                    };

                  }
                )
              );
            in
            nixosConfigs'
            // {
              # ixeal-spark
              ixeal-spark = nixosConfigs.wsl.extendModules {

                modules = [
                  {
                    nixpkgs.hostPlatform = rawLib.mkForce "aarch64-linux";
                    networking.hostName = rawLib.mkForce "spark";
                    networking.domain = rawLib.mkForce "ixeal.local";
                  }
                ];
              };

              # laptop
              ixeal-matthieu = nixosConfigs.wsl.extendModules {

                modules = [
                  {
                    nixpkgs.hostPlatform = "x86_64-linux";
                    networking.hostName = rawLib.mkForce "ixeal-matthieu";
                    networking.domain = rawLib.mkForce "ixeal.local";
                  }
                ];
              };
            };

          nixosConfigsWithoutSecrets = rawLib.mapAttrs' disableSecrets nixosConfigs;
        in
        nixosConfigs // nixosConfigsWithoutSecrets;

      # TODO scan hm/{modules, profiles} folder
      homeProfiles = pureLib.importFiles ./hm/profiles // {
        # TODO importdir should check for default.nix
        neovim = ./hm/profiles/neovim;

        # teto-desktop = ./hm/profiles/teto-desktop.nix;
      };

      inherit tetosLib;

      homeModules = pureLib.importFiles ./hm/modules // {
        nixpkgs-monitor = import ./hm/modules/services/nixpkgs-monitor.nix;
      };

      # nixos/profiles/foo.nix and nixos/profiles/foo/ both map to nixosProfiles.foo
      # (having both throws)
      nixosProfiles = pureLib.importFilesAndDirs ./nixos/profiles // {
        teto = nixos/users/teto/teto.nix;
      };

      nixosModules = tetosLib.importFiles ./nixos/modules // {
        default-hm = self.nixosProfiles.hm-default;
      };

      # autoload via lib.importDirectories
      templates = {

        haskell = {
          path = ./templates/haskell;
          description = "A flake to help develop haskell libraries.";
        };
        lua = {
          path = ./templates/lua;
          description = "A flake to help develop lua libraries.";
        };
        python = {
          # now it's u
          path = ./templates/python;
          description = "A flake to help develop poetry-based python packages";
        };
      };

      # TODO autoload overlays
      overlays = {

        haskell = import ./overlays/haskell.nix;
        overrides = import ./overlays/overrides.nix {
          inherit
            # for pass-perso
            secretsFolder
            ;
          # flakeSelf = self;
        };
        python = import ./overlays/python.nix;
        lua = import ./overlays/lua.nix;
      };

      # the 'deploy' entry is used by 'deploy-rs' to deploy our nixosConfigurations
      # if it doesn't work you can always fall back to the vanilla nixos-rebuild:
      deploy = import ./deploy.nix {
        inherit
          secrets
          lib
          ;
        flakeSelf = self;
      };

    };
}
#+END_SRC nix
