{ lib, ... }:
{
  den.aspects.core.tuigreet = {
    description = ''
      A terminal login greeter on NixOS, run by greetd. It discovers installed
      Wayland sessions and remembers the last user and session.
    '';

    nixos =
      { config, pkgs, ... }:
      {
        services.greetd = {
          enable = true;
          useTextGreeter = true;
          settings.default_session.command = lib.concatStringsSep " " [
            (lib.getExe pkgs.tuigreet)
            "--remember"
            "--remember-session"
            "--sessions"
            "${config.services.displayManager.sessionData.desktops}/share/wayland-sessions"
          ];
        };
      };
  };
}
