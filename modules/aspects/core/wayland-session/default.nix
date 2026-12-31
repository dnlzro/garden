{ den, ... }:
{
  den.aspects.core.wayland-session = {
    description = ''
      What Wayland compositors need around them on NixOS: a lock screen, commands
      for the volume and brightness keys, a clipboard tool, and the cursor, font,
      and terminal that their configs name. `apps.niri` and `apps.sway` bring it.

      The power button locks the screen, then the machine goes to sleep after 30
      seconds without activity, like on a Mac. Closing the lid locks the screen
      before it sleeps. The lock screen looks and works like `core.login-screen`,
      and takes a fingerprint or the password. If it keeps crashing, Hyprlock
      takes over.
    '';

    includes = with den.aspects; [
      apps.foot
      core.cursor
      fonts.system-ui
    ];

    nixos =
      { pkgs, ... }:
      let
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
        imports = [ ./_lock.nix ];

        environment.systemPackages = [
          brightness-hud
          volume-hud
          pkgs.wl-clipboard
        ];

        # The compositors bind the power button. logind still handles holding it.
        services.logind.settings.Login.HandlePowerKey = "ignore";
      };
  };
}
