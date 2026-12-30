{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;
  cfg = config.services.auto-reboot;
  inherit (config.services.boot-rollback) internals;

  autoReboot = pkgs.writeShellApplication {
    name = "auto-reboot";
    runtimeInputs = [
      config.systemd.package
      pkgs.coreutils
      pkgs.findutils
      pkgs.gnused
      pkgs.jq
      pkgs.util-linux
      internals.fallbackEntry
      internals.nextEntry
    ];
    runtimeEnv = {
      inherit (internals) INSTALLED LAST_WORKING;
      ATTEMPTED = "/var/lib/auto-reboot/attempted";
      BLOCKERS = cfg.blockers;
      WAIT_MINUTES = cfg.waitMinutes;
    };
    text = builtins.readFile ./auto-reboot.bash;
  };
in
{
  imports = [ ../boot-rollback ];

  options.services.auto-reboot = {
    enable = mkOption {
      type = types.bool;
      default = false;
      description = ''
        Whether to reboot on a schedule when a deployment needs it. This turns on
        `services.boot-rollback`, which has its own requirements.
      '';
    };
    time = mkOption {
      type = types.str;
      example = "04:00 America/Toronto";
      description = "When to reboot, as a systemd calendar time (see {manpage}`systemd.time(7)`).";
    };
    blockers = mkOption {
      type = types.attrsOf types.str;
      default = { };
      example = lib.literalExpression ''
        {
          backup = lib.getExe (
            pkgs.writeShellScriptBin "backup-blocker" '''
              [[ ! -e /run/backup-running ]] || echo "a backup is running"
            '''
          );
        }
      '';
      description = ''
        Paths of programs that can hold off a reboot. Each prints the reason, or
        nothing if there isn't one. It also holds off the reboot if it fails, or
        takes longer than a minute.

        Logins, shutdown inhibitors, running switches, and Nix's scheduled
        cleanup always hold off a reboot. So does having no generation to go back
        to.
      '';
    };
    waitMinutes = mkOption {
      type = types.ints.unsigned;
      default = 20;
      description = ''
        How long to wait for whatever is holding off a reboot. After that, it's
        left for the next scheduled time.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    services.boot-rollback.enable = true;

    systemd.services.auto-reboot = {
      description = "Reboot if a deployment needs it";
      startAt = cfg.time;
      restartIfChanged = false;
      serviceConfig = {
        Type = "oneshot";
        StateDirectory = "auto-reboot";
        ExecStart = lib.getExe autoReboot;
      };
    };
  };
}
