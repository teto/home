{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.batctl;

  setArgs =
    if cfg.preset != null then
      [
        "--preset"
        cfg.preset
      ]
    else
      lib.optionals (cfg.start != null) [
        "--start"
        (toString cfg.start)
      ]
      ++ [
        "--stop"
        (toString cfg.stop)
      ];
in
{
  options.services.batctl = {
    enable = lib.mkEnableOption "setting battery charge thresholds with batctl at boot";

    package = lib.mkPackageOption pkgs "batctl" { };

    preset = lib.mkOption {
      type = lib.types.nullOr (
        lib.types.enum [
          "max-lifespan"
          "balanced"
          "full-charge"
          "plugged-in"
        ]
      );
      default = null;
      example = "balanced";
      description = "Named batctl preset. When set, `start` and `stop` are ignored.";
    };

    start = lib.mkOption {
      type = lib.types.nullOr (lib.types.ints.between 0 100);
      default = null;
      example = 40;
      description = "Battery level (%) below which charging starts.";
    };

    stop = lib.mkOption {
      type = lib.types.ints.between 1 100;
      default = 80;
      description = "Battery level (%) at which charging stops.";
    };

    reapplyOnResume = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Re-apply thresholds after resuming from suspend/hibernate, since some firmwares reset them.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.preset != null || cfg.start == null || cfg.start < cfg.stop;
        message = "services.batctl.start must be lower than services.batctl.stop";
      }
    ];

    environment.systemPackages = [ cfg.package ];

    systemd.services.batctl = {
      description = "Set battery charge thresholds with batctl";
      wantedBy = [ "multi-user.target" ] ++ lib.optional cfg.reapplyOnResume "post-resume.target";
      after = lib.optional cfg.reapplyOnResume "post-resume.target";

      serviceConfig = {
        Type = "oneshot";
        ExecStart = lib.escapeShellArgs (
          [
            (lib.getExe cfg.package)
            "set"
          ]
          ++ setArgs
        );
      };
    };
  };
}
