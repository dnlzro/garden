{ den, ... }:
{
  den.aspects.apps.sway = {
    description = ''
      Sway, a tiling Wayland compositor for NixOS. Its config is linked in
      place so you can edit it without a rebuild. It brings the cursor, font,
      and terminal its config names.

      The power button locks the screen, then the machine goes to sleep after 30
      seconds without activity, like on a Mac. Closing the lid locks the screen
      before it sleeps. Hyprlock unlocks it with a fingerprint or the password.

      wob shows the volume and brightness in the middle of Sway's bar for a
      moment when you change them.
    '';

    # The cursor, font, and terminal are named in ./config
    includes = with den.aspects; [
      apps.foot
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

        # Finds Quickshell in the session's PATH, since only apps.niri brings it
        show-level = pkgs.writeShellApplication {
          name = "show-level";
          runtimeInputs = [ pkgs.coreutils ];
          text = builtins.readFile ./show-level.bash;
        };

        brightness-hud = pkgs.writeShellApplication {
          name = "brightness-hud";
          runtimeInputs = with pkgs; [
            brightnessctl
            gawk
            jq
            show-level
            util-linux
          ];
          text = builtins.readFile ./brightness-hud.bash;
        };

        volume-hud = pkgs.writeShellApplication {
          name = "volume-hud";
          runtimeInputs = with pkgs; [
            gawk
            show-level
            wireplumber
          ];
          text = builtins.readFile ./volume-hud.bash;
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
          brightness-hud
          volume-hud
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

        # Blends into Sway's bottom bar (same #323232 colour and 24px height)
        services.wob = {
          enable = true;
          settings = {
            "" = {
              timeout = 1000;
              width = 240;
              height = 24;
              border_offset = 0;
              border_size = 0;
              bar_padding = 9;
              anchor = "bottom center";
              margin = 0;
              background_color = "323232ff";
              bar_color = "ffffffff";
              border_color = "323232ff";
            };
            "style.muted" = {
              background_color = "323232ff";
              bar_color = "707070ff";
              border_color = "323232ff";
            };
          };
        };
      };
  };
}
