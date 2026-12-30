{
  config,
  lib,
  ...
}:
let
  cfg = config.programs.tmux;
in
{
  options.programs.tmux.statuslineAtTop = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "Whether to display the tmux status line at the top of the screen instead of the bottom.";
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      (lib.mkIf cfg.statuslineAtTop {
        programs.tmux.extraConfig = ''
          set-option -g status-position top
        '';
      })
      {
        programs.tmux = {

          shortcut = "a";
          disableConfirmationPrompt = true;
          sensibleOnTop = true;
          baseIndex = 1;

          keyMode = "vi";
          customPaneNavigationAndResize = true;

          clock24 = true;
          # Override the hjkl and HJKL bindings for pane navigation and resizing in VI mode.
          # customPaneNavigationAndResize = true;
          # disableConfirmationPrompt
          historyLimit = 10000;
          focusEvents = true;

        };
      }
    ]
  );
}
