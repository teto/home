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

  config = lib.mkIf (cfg.enable && cfg.statuslineAtTop) {
    programs.tmux.extraConfig = ''
      set-option -g status-position top
    '';
  };
}
