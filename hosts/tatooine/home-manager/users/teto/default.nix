# home-manager specific config from
{
  # config,
  lib,
  pkgs,
  dotfilesPath,
  # withSecrets,
  flakeSelf,
  ...
}:
let
  haumea = flakeSelf.inputs.haumea;

  autoloadedTeto =
    { pkgs, ... }@args:
    haumea.lib.load {
      src = lib.fileset.toSource {
        root = ./.;
        fileset = lib.fileset.difference ./. ./default.nix;
      };

      inputs = args // {
        inputs = flakeSelf.inputs;
      };
      transformer = [
        haumea.lib.transformers.liftDefault
        (haumea.lib.transformers.hoistLists "_imports" "imports")
      ];
    };
in
{

  imports = [
    autoloadedTeto
    flakeSelf.homeProfiles.teto-desktop
    flakeSelf.homeProfiles.experimental
    flakeSelf.homeProfiles.neovim
    flakeSelf.homeProfiles.sway

    # neovim should come from the nixos profile
    flakeSelf.homeModules.nextcloud-client
    flakeSelf.homeModules.llama-cpp

    flakeSelf.homeProfiles.remarkable
    flakeSelf.homeProfiles.wezterm
  ];

  xdg.configHome = "${dotfilesPath}/config";

  # programs.memento.enable = true;
  home.stateVersion = "26.05";

  home.sessionPath = [
    # "$HOME/.local/bin"
  ];

  # just to test ~/.profile
  # nix.useXdg = true;

  # broken on unstable because python2
  # services.opensnitch-ui.enable = false;

  # TODO enable sandboxing
  # programs.claude-code.enable = false;

  home.packages = [
    # pkgs.claude-code
    # flakeSelf.inputs.nixos-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.llama-cpp
    # for the manpage at least
    flakeSelf.inputs.llama-cpp.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  package-sets = {
    livecoding = false;
    bluetooth = true;
    finance = true;

    jellyfin = true;

    enableDesktopGUIPackages = true;
    enableIMPackages = true;
    scientificSoftware = true;
    energy = true;
    wifi = true;
    llms = false;
    japanese = true;
  };

  # tow-config / stow-home ?
  # home.file.".inputrc" = {
  #   # dotfilesPath
  #   source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/home/home/dot-inputrc";
  # };

  # xdg.configFile = {
  #   "zsh" = {
  #     source = config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/.dotfiles/.config/zsh";
  #     recursive = true;
  #   };
  #   # ...
  # };

}
