{
  # lib,
  # config,
  ...
}:
{

  # vi mode: also set via readline's `editing-mode = "vi"` in hm/profiles/readline.nix,
  # but `set -o vi` keeps this profile self-contained when readline.nix isn't imported
  programs.bash = {
    enable = true;
    enableCompletion = true;

    # goes to .profile
    # sessionVariables = {
    #   HISTTIMEFORMAT = "%d.%m.%y %T ";
    # };

    # "ignorespace"
    historyControl = [ ];
    historyIgnore = [
      "ls"
      "pwd"
    ];
    # shellOptions = [ "histappend" "checkwinsize" "extglob" "globstar" "checkjobs" ];
    # historyFile = "$XDG_CACHE_HOME/bash_history";
    shellAliases = {
      dmesg = "dmesg --color=always|less";

    };


    initExtra = ''
      set -o vi
    '';

    # bashrcExtra = ''
    #
    #   '';
  };

}
