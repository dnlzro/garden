{
  aspectPath,
  den,
  inputs,
  lib,
  ...
}:
let
  description = ''
    comin that runs only overnight. Include it instead of core.comin on hosts that
    shouldn't fetch, evaluate or switch while you're using them (i.e., interactive,
    graphical environments).

    Currently nix-darwin only.
  '';

  hour = 3;
  minute = 30;
  # On battery power, skip the night below this charge (%)
  minBattery = 50;

  pad = lib.fixedWidthNumber 2;
  # Five minutes early, wrapping around midnight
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
        # Longest of the remotes' poll periods (seconds)
        pollPeriod = lib.foldl' lib.max 0 (map (remote: remote.poller.period) cfg.remotes);
        nightly = pkgs.writeShellApplication {
          name = "comin-nightly";
          runtimeInputs = [
            cfg.package
            pkgs.jq
          ];
          runtimeEnv = {
            LABEL = label;
            MIN_BATTERY = toString minBattery;
            # Idle for a poll period, plus some to fetch, rounded up to the
            # script's 10-second checks
            IDLE_SECONDS = toString ((pollPeriod + 30 + 9) / 10 * 10);
            # core.comin's notifier, which already sends build and deploy hooks
            NOTIFY = cfg.postBuildCommand;
          };
          text = builtins.readFile ./nightly.bash;
        };
      in
      lib.optionalAttrs (inputs ? comin) {
        # Only started by the job below. Activation reloads comin when its plist
        # changes; this also keeps that from starting it.
        launchd.daemons.comin.serviceConfig = {
          KeepAlive = lib.mkForce false;
          RunAtLoad = lib.mkForce false;
        };

        environment.systemPackages = [ nightly ];

        launchd.daemons.comin-nightly.serviceConfig = {
          # Through the current system's profile, so the plist (and so the
          # job, which activation would reload) only changes with the time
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

        # Note this replaces any other `pmset repeat` schedule. When removing
        # this aspect, clear it with `sudo pmset repeat cancel`.
        system.activationScripts.postActivation.text = ''
          pmset repeat wakeorpoweron MTWRFSU ${wakeAt}
        '';

        # newsyslog rotates by renaming, and comin keeps writing to the file it
        # was started with. That's fine here, since comin only runs at night
        # and starts afresh each time. Not compressed, so anything still
        # written to the rotated file stays readable.
        environment.etc."newsyslog.d/comin.conf".text = ''
          # logfilename      [owner:group] mode count size when flags
          /var/log/comin.log               644  7     1024 *    -
        '';
      };
  };
}
