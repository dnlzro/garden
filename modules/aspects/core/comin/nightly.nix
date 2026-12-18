{
  aspectPath,
  den,
  inputs,
  lib,
  ...
}:
let
  description = ''
    Runs comin only overnight. Include it instead of core.comin on hosts that
    shouldn't fetch, evaluate, or switch while you're using them (i.e.,
    interactive, graphical environments).

    comin runs at ${pad hour}:${pad minute}, and macOS wakes the Mac 5 minutes
    before. On battery below ${toString minBatteryPercent}%, it skips that
    night. Its log is `/var/log/comin.log`.

    Currently nix-darwin only.
  '';

  hour = 3;
  minute = 30;
  minBatteryPercent = 50;

  pad = lib.fixedWidthNumber 2;
  wakeAt =
    let
      total = lib.mod (hour * 60 + minute - 5 + 1440) 1440;
    in
    "${pad (total / 60)}:${pad (lib.mod total 60)}:00";
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = [ den.aspects.core.comin ];

    nixos.assertions = [
      {
        assertion = false;
        message = "core.comin.nightly only supports nix-darwin so far; include core.comin instead.";
      }
    ];

    darwin =
      { config, pkgs, ... }:
      let
        cfg = config.services.comin;
        label = config.launchd.daemons.comin.serviceConfig.Label;
        pollPeriod = lib.foldl' lib.max 0 (map (remote: remote.poller.period) cfg.remotes);
        nightly = pkgs.writeShellApplication {
          name = "comin-nightly";
          runtimeInputs = [
            cfg.package
            pkgs.jq
          ];
          runtimeEnv = {
            LABEL = label;
            MIN_BATTERY = toString minBatteryPercent;
            IDLE_SECONDS = toString ((pollPeriod + 30 + 9) / 10 * 10);
            NOTIFY = cfg.postBuildCommand;
          };
          text = builtins.readFile ./nightly.bash;
        };
      in
      lib.optionalAttrs (inputs ? comin) {
        launchd.daemons.comin.serviceConfig = {
          KeepAlive = lib.mkForce false;
          RunAtLoad = lib.mkForce false;
        };

        environment.systemPackages = [ nightly ];

        launchd.daemons.comin-nightly.serviceConfig = {
          ProgramArguments = [
            "/usr/bin/caffeinate"
            "-i"
            "-s"
            "/run/current-system/sw/bin/comin-nightly"
          ];
          StartCalendarInterval = [
            {
              Hour = hour;
              Minute = minute;
            }
          ];
          StandardOutPath = "/var/log/comin.log";
          StandardErrorPath = "/var/log/comin.log";
        };

        # NOTE: macOS keeps only one repeating wake or power-on event, so this
        # replaces any other. When removing this aspect, clear it with
        # `sudo pmset repeat cancel`.
        system.activationScripts.postActivation.text = ''
          pmset repeat wakeorpoweron MTWRFSU ${wakeAt}
        '';

        # NOTE: newsyslog rotates by renaming, and comin keeps writing to the
        # file it was started with. That's fine here, since comin only runs at
        # night and starts afresh each time.
        environment.etc."newsyslog.d/comin.conf".text = ''
          # logfilename      [owner:group] mode count size when flags
          /var/log/comin.log               644  7     1024 *    -
        '';
      };
  };
}
