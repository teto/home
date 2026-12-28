{
  lib,
  ...

}:
{
  imports = [

    # flakeSelf.homeProfiles.neovim
  ];

  home.stateVersion = "26.11";

  # root profile: Must have exactly one default Firefox profile but found 0
  # lib.mkForce 
  programs.firefox.enable = false;

}
