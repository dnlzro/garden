{ den, ... }:
{
  den.aspects.core.wayland-session = {
    description = ''
      What Wayland compositors need around them on NixOS: a lock screen, commands
      for the volume and brightness keys, a clipboard tool, and the cursor, font,
      and terminal that their configs name. `apps.niri` and `apps.sway` bring it.

      The power button locks the screen, then the machine goes to sleep after 30
      seconds without activity, like on a Mac. Closing the lid locks the screen
      before it sleeps. Hyprlock unlocks it with a fingerprint or the password.
    '';

    includes = with den.aspects; [
      apps.foot
      core.cursor
      fonts.system-ui
    ];

    nixos =
      { pkgs, ... }:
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
        environment.systemPackages = [
          lock-screen
          lock-on-sleep
          brightness-hud
          volume-hud
          pkgs.wl-clipboard
        ];

        # Hyprlock only uses PAM for the password. It talks to fprintd itself,
        # so it can wait for both at once.
        security.pam.services.hyprlock.fprintAuth = false;

        # The compositors bind the power button. logind still handles holding it.
        services.logind.settings.Login.HandlePowerKey = "ignore";
      };
  };
}
