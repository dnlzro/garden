{ den, ... }:
{
  den.aspects.apps.sway = {
    description = ''
      Sway, a tiling Wayland compositor for NixOS. Its config is linked in
      place so you can edit it without a rebuild. It brings the cursor and font
      its config names.

      The power button locks the screen, then the machine goes to sleep after 30
      seconds without activity, like on a Mac. Closing the lid locks the screen
      before it sleeps. Hyprlock unlocks it with a fingerprint or the password.
    '';

    # The cursor and font are named in ./config
    includes = with den.aspects; [
      core.cursor
      fonts.system-ui
    ];

    nixos =
      { config, pkgs, ... }:
      let
        lock-screen = pkgs.writeShellApplication {
          name = "lock-screen";
          runtimeInputs = with pkgs; [
            hyprlock
            swayidle
          ];
          runtimeEnv = {
            HYPRLOCK_CONFIG = "${./hyprlock.conf}";
            SLEEP_AFTER_SECONDS = 30;
          };
          text = builtins.readFile ./lock-screen.bash;
        };

        # Runs for the whole session, and locks before any sleep, including
        # closing the lid.
        lock-on-sleep = pkgs.writeShellApplication {
          name = "lock-on-sleep";
          runtimeInputs = with pkgs; [
            hyprlock
            swayidle
          ];
          runtimeEnv.HYPRLOCK_CONFIG = "${./hyprlock.conf}";
          text = ''
            # Hyprlock runs until unlocked, so just give it a moment to lock
            # shellcheck disable=SC2016
            exec swayidle -w before-sleep 'hyprlock --config "$HYPRLOCK_CONFIG" & sleep 1'
          '';
        };
      in
      {
        programs.sway = {
          enable = true;
          wrapperFeatures.gtk = true;

          # When started from the login screen or a console, log to the journal
          # so no text flashes on screen before Sway appears
          extraSessionCommands = ''
            if [[ "$(${pkgs.coreutils}/bin/readlink /proc/$$/fd/1)" == /dev/tty[0-9]* ]]; then
              exec ${config.systemd.package}/bin/systemd-cat --identifier=sway "$0" "$@"
            fi

            # NixOS doesn't pass this on to systemd, but Electron apps started
            # from there (e.g., by Vicinae) need it. Otherwise, they use X11,
            # which is blurry with fractional scaling.
            export XDG_SESSION_TYPE=wayland
            ${config.systemd.package}/bin/systemctl --user import-environment XDG_SESSION_TYPE || true
          '';
        };

        environment.systemPackages = [
          lock-screen
          lock-on-sleep
          pkgs.slurp
          pkgs.wl-clipboard
        ];

        # Hyprlock only uses PAM for the password. It talks to fprintd itself,
        # so it can wait for both at once.
        security.pam.services.hyprlock.fprintAuth = false;

        # Sway's config binds the power button. logind still handles holding it.
        services.logind.settings.Login.HandlePowerKey = "ignore";
      };

    homeManager =
      { config, ... }:
      {
        xdg.configFile."sway/config" = config.lib.file.mkSymlink ./config;
      };
  };
}
