{ lib }:
{
  /**
    Maps over folders in folder
  */
  importDirectories =
    folder: transformEntry:

    let
      # transformEntry = lib.id;
      pred = key: val: val == "directory";

      folders = lib.mapAttrs' transformEntry (lib.filterAttrs pred (builtins.readDir folder));
    in
    folders;

  importFiles =
    folder:
    let
      genKey = str: lib.replaceStrings [ ".nix" ] [ "" ] (baseNameOf (toString str));

      pred = name: val: lib.strings.hasSuffix ".nix" name;

      transformEntry =
        filename: val:
        let
          key = genKey filename;
          val' = folder + "/${filename}";
        in

        lib.nameValuePair key val';

      listOfModules = lib.mapAttrs' transformEntry (lib.filterAttrs pred (builtins.readDir folder));

    in
    listOfModules;

  /**
    Like importFiles, but subdirectories are exposed as well:
    - `folder/foo.nix`  => foo = folder/foo.nix
    - `folder/foo/`     => foo = folder/foo           (if foo/default.nix exists)
                           foo = { imports = [ folder/foo/*.nix ]; }   (otherwise)
    Having both `foo.nix` and `foo/` is ambiguous and aborts evaluation.
  */
  importFilesAndDirs =
    folder:
    let
      entries = builtins.readDir folder;
      isNixFile = name: type: type != "directory" && lib.hasSuffix ".nix" name;
      isDir = _name: type: type == "directory";

      files = lib.mapAttrs' (
        name: _: lib.nameValuePair (lib.removeSuffix ".nix" name) (folder + "/${name}")
      ) (lib.filterAttrs isNixFile entries);

      dirs = lib.mapAttrs (
        name: _:
        let
          dir = folder + "/${name}";
          dirEntries = builtins.readDir dir;
        in
        if dirEntries ? "default.nix" then
          dir
        else
          {
            _file = toString dir;
            imports = map (f: dir + "/${f}") (builtins.attrNames (lib.filterAttrs isNixFile dirEntries));
          }
      ) (lib.filterAttrs isDir entries);

      conflicts = builtins.attrNames (builtins.intersectAttrs files dirs);
    in
    if conflicts != [ ] then
      throw "importFilesAndDirs ${toString folder}: ambiguous entries, both '<name>.nix' and '<name>/' exist for: ${lib.concatStringsSep ", " conflicts}"
    else
      files // dirs;

  /**
    default system
    modules: List
  */
  mkNixosSystem =
    {
      modules, # array
      withSecrets, # bool
      # hostname,
      overlays,
      cudaSupport,
      ...
    }@attrs:
    let
      allowUnfreePredicate =
        pkg:
        let
          ensureList = x: if builtins.isList x then x else [ x ];
          hasCudaLicense =
            package:
            builtins.all (
              license:
              license.free
              || builtins.elem license.shortName [
                "CUDA EULA"
                "cuDNN EULA"
                "cuSPARSELt EULA"
                "cuTENSOR EULA"
                "NVidia OptiX EULA"
              ]
            ) (ensureList package.meta.license);
          pkgName = lib.getName pkg;
        in
        if hasCudaLicense "cuda" pkgName then
          true
        else
          builtins.elem pkgName [
            "antigravity-cli"
            "Oracle_VM_VirtualBox_Extension_Pack"
            "Oracle_VirtualBox_Extension_Pack"
            "jocalsend"
            "codeium"
            "claude-code"
            "mistral-vibe"

            "ec2-api-tools"
            "google-chrome"
            # "slack"

            "saxonche" # required for docling
            "steam"
            "steam-original"
            "steam-runtime"
            "steam-run"
            "steam-unwrapped"
            "sublimetext3"
            "vault"
            "vscode"
            "vscode-extension-ms-vsliveshare-vsliveshare"
            "xmind"
            "zoom"
          ];

      nixpkgsConfig = {
        # on desktop
        inherit cudaSupport;
        # nvidia.acceptLicense = true;
        # cudaCapabilities = [ "13.0" ]; # can speed up some builds ?
        checkMeta = false;
        # showDerivationWarnings = ["maintainerless"];
        permittedInsecurePackages = [
          "qutebrowser-3.7.0"
        ];
        allowUnfree = true;
        # this list makes me wanna vomit (except steam maybe because they do good for linux),
        # and sublime because guy has to eat
        inherit allowUnfreePredicate;

        problems.handlers = {
          # vllm.broken = "warn"; # or "ignore"
        };
      };

    in
    # set it via nixpkgs.system.
    # nixpkgs.pkgs
    lib.nixosSystem (
      lib.recursiveUpdate
        (removeAttrs attrs [
          "withSecrets"
          "hostname"
          "cudaSupport"
          "overlays"
        ])
        {
          # system = "x86_64-linux";
          # inherit pkgs;
          modules = [
            # flakeSelf.inputs.sops-nix.nixosModules.sops
            # flakeSelf.inputs.hm.nixosModules.home-manager
            #
            # # own module
            # flakeSelf.nixosModules.tetos

            {
              nixpkgs.overlays = overlays ++ [

                # define our own lib

              ];
              nixpkgs.config = nixpkgsConfig;
              # nixpkgs.hostPlatform.
              tetos.withSecrets = withSecrets;
            }

          ]
          ++ modules;

          # specialArgs = {
          #   inherit dotfilesPath secretsFolder;
          #   inherit flakeSelf;
          #   inherit
          #     withSecrets
          #     secrets
          #     hostname
          #     lib
          #     ;
          # };

        }
    );

}
