{
  den,
  lib,
  ...
}:
{
  den.aspects.core.login-screen = {
    description = ''
      A login screen for `apps.niri`, made with Quickshell. It only shows the
      time, which turns into dots as you type your password, or into a
      fingerprint when you touch the sensor. Move the pointer for buttons to
      sleep, restart, or shut down.

      It's for a machine with one user. You can type while it's waiting for a
      finger, and it's light or dark depending on whether the sun is up, using
      the location in `core.dark-mode`.

      If it crashes, you get a plain text login instead.
    '';

    includes = with den.aspects; [
      core.cursor
      fonts.system-ui
    ];

    # Font and shader caches
    cache = "/var/lib/login-screen";

    nixos =
      { config, pkgs, ... }:
      let
        users = lib.attrNames config.home-manager.users;
        user = config.home-manager.users.${lib.head users};
        darkman = user.services.darkman.settings;
      in
      {
        imports = [ ./_module.nix ];

        assertions = [
          {
            assertion = lib.length users == 1;
            message = "`core.login-screen` only works with one Home Manager user, but there are ${toString (lib.length users)}.";
          }
        ];

        garden.login-screen = {
          user = lib.head users;
          # The UI font is only installed for the user
          fonts = "${user.home-files}/.config/fontconfig/conf.d";
          cursorTheme = pkgs.apple-cursor;
          latitude = darkman.lat or null;
          longitude = darkman.lng or null;
        };
      };
  };

  # Takes several minutes, and compiles greetd first, so it's not one of the
  # flake's checks. To run it by hand:
  #
  #   nix build .#login-screen-test
  garden.ci.jobs.login-screen = {
    description = "Test the login and lock screens";
    pushBranches = [ "main" ];
    pullRequests = true;
    paths = [
      "modules/aspects/core/login-screen/**"
      "modules/aspects/core/wayland-session/**"
    ];
    # For what nixpkgs changes: Sundays at noon UTC
    schedule = "0 12 * * 0";
    run = "nix build --print-build-logs .#login-screen-test";
    timeout = 30;
  };

  perSystem =
    { pkgs, ... }:
    {
      legacyPackages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        login-screen-test = pkgs.testers.runNixOSTest (import ./_test.nix { inherit pkgs; });
      };
    };
}
