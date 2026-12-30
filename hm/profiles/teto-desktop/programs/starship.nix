{
  pkgs,
  ...
}:
# don't enable it since it will override my zle-keymap-select binding
{
  enable = true;
  # enableZshIntegration = true;
  enableBashIntegration = true;
  enableFishIntegration = false;
  package = pkgs.starship.overrideAttrs (oa: {
    patches = (oa.patches or [ ]) ++ [
    ];
  });
  # settings = {};
}
