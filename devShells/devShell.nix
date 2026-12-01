{
  pkgs,
  secrets,
  self,
  ...
}:
let
  myLisp =
    (pkgs.sbcl.withPackages (
      ps: with ps; [
        # lips utilities (logging etc)
        # https://alexandria.common-lisp.dev/draft/alexandria.html
        alexandria
        adopt # for parsers
        clingon # cli parser
        linedit
      ]
    )).overrideAttrs
      (old: {
        # ASDF uses empty colon-separated fields to inherit its configuration;
        # makeBinaryWrapper rejects them as if these variables were PATH.
        nativeBuildInputs = map (
          input: if input == pkgs.makeBinaryWrapper then pkgs.makeWrapper else input
        ) old.nativeBuildInputs;
        # The upstream registry-to-translation conversion assumes every entry
        # ends in //, which no longer holds. Keep precompiled store files in place.
        installPhase =
          pkgs.lib.replaceStrings
            [ ''--prefix ASDF_OUTPUT_TRANSLATIONS : "$(echo $CL_SOURCE_REGISTRY | sed s,//:,::,g):"'' ]
            [ ''--set ASDF_OUTPUT_TRANSLATIONS "${builtins.storeDir}:${builtins.storeDir}:"'' ]
            old.installPhase;
      });

  treefmt-home = self.inputs.treefmt-nix.lib.mkWrapper pkgs (import ../tetos/treefmt.nix);
in
pkgs.mkShell {
  name = "dotfiles-shell";

  # - I need sops to edit my secrets
  # - git-crypt
  buildInputs =
    with pkgs;
    [
      age
      bitwarden-cli # to sync passwords
      disko
      dmidecode
      qrencode # to plot qrcodes and "show" secrets to smartphone
      self.inputs.deploy-rs.packages.${stdenv.hostPlatform.system}.deploy-rs
      expect # to pipe into deploy-rs
      fzf # for just's "--select"
      git-crypt # to run `git-crypt export-key`
      gpg-tui
      just # to run justfiles

      lua5_1 # for tests
      myLisp
      nix-output-monitor
      # nodejs # what for ?
      # termscp-matt
      openssl # to inspect certificates

      # TODO restore comes from the overlay
      # to filter out noctalia sections
      # the python version (not the rust one with same name)
      toml-cli-python 
      treefmt-home # use formatter instead ?
      # pkgs.git-branch-monitor

      ripgrep
      # rustic # testing against restic
      secretspec # to decrypt secrets

      steghide # for steganography
      sops # to decrypt secrets
      ssh-to-age

      # to generate certificates
      step-cli # 'step' command
      step-ca

      tomb # vault
      self.inputs.nixos-anywhere.packages.${stdenv.hostPlatform.system}.nixos-anywhere

      # boot debug
      # chntpw # broken to edit BCD (Boot configuration data) from windows
      efibootmgr

      smartmontools # for smartctl

      magic-wormhole-rs # to transfer secrets

      rlwrap # poor solution to wrap sbcl

      stow # tool to create symlinks, useful for "just stow-config"

      wormhole-rs # "wormhole-rs send"
      wireguard-tools # for 'wg'

      lazyrsync # to exchange secrets
    ]
    ++ [
      # removed because it was using IFD and we use firefox policies instead
      # self.inputs.firefox2nix.packages.${system}.default
    ];

  # TODO set SOPS_A
  shellHook =
    let
      # this required secrets which is bad on new system
      generatedJustfile = pkgs.writeText "justfile.generated" ''
        test-msmtp-send-mail:
            # TODO generate the mail headers
            cat contrib/2025-05-04-21.38.53.mail | msmtp --read-envelope-from --read-recipients -afastmail ${secrets.users.teto.email}
      '';
    in
    # RUSTIC_REPOSITORY
    # ln -sf ${generatedJustfile} justfile.generated

    ''
      SOPS_NIX_FOLDER="''${XDG_CONFIG_HOME:-~/.config}/sops-nix"
      export SOPS_AGE_KEY_FILE=$PWD/secrets/age.key
      # TODO rely on scripts/load-restic.sh now ?
      export RESTIC_REPOSITORY_FILE=''${SOPS_NIX_FOLDER}/restic/teto-bucket
      export RESTIC_PASSWORD_FILE=
      export RUSTIC_REPOSITORY=$(cat ''${SOPS_NIX_FOLDER}/restic/teto-bucket)
      source "$XDG_CONFIG_HOME"/bash/aliases.sh

      echo "Run just ..."
      echo "To work with sbcl:"
      echo '* (load (sb-ext:posix-getenv "ASDF"))'
      echo "* (asdf:load-system 'alexandria)"

      alias lisp="rlwrap --remember --complete-filenames sbcl"
    '';
}
