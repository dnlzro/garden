{ den, ... }:
{
  den.aspects.apps.sway = {
    description = ''
      Sway, a tiling Wayland compositor for NixOS. Its config is linked in
      place so you can edit it without a rebuild. It brings the cursor and font
      its config names.

      The power button locks the screen, then the machine goes to sleep after 30
      seconds without activity, like on a Mac. Hyprlock unlocks it with a
      fingerprint or the password. Only the power button locks the screen:
      closing the lid puts the machine to sleep without locking it.
    '';

    # The cursor and font are named in ./config
    includes = with den.aspects; [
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
      in
      {
        programs.sway = {
          enable = true;
          wrapperFeatures.gtk = true;
        };

        environment.systemPackages = [
          lock-screen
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
