{
  den.aspects.macos.launchd-env = {
    description = ''
      Copies every `home.sessionVariables` entry into your launchd session, so
      GUI apps launched from Finder, Spotlight, or the Dock see the same
      environment as your shell. Entries that contain `$` are skipped, since
      launchd doesn't expand shell syntax.

      This is a per-user, Home Manager equivalent of nix-darwin's
      `launchd.user.envVariables`, which needs `system.primaryUser` set. This
      aspect doesn't.

      A launchd agent runs `launchctl setenv` for each variable at login. Home
      Manager reloads the agent when the variables change, so it runs again then.

      Removing a variable doesn't unset it in the current session. It stays until
      you log out or reboot, or run `launchctl unsetenv NAME`.
    '';

    homeDarwin =
      { config, lib, ... }:
      let
        variables = lib.filterAttrs (_: v: !lib.hasInfix "$" v) (
          lib.mapAttrs (_: toString) config.home.sessionVariables
        );
      in
      {
        launchd.agents.setenv = lib.mkIf (variables != { }) {
          enable = true;
          config = {
            ProgramArguments = [
              "/bin/sh"
              "-c"
              (lib.concatStringsSep "\n" (
                lib.mapAttrsToList (
                  name: value:
                  "/bin/launchctl setenv ${
                    lib.escapeShellArgs [
                      name
                      value
                    ]
                  }"
                ) variables
              ))
            ];
            RunAtLoad = true;
          };
        };
      };
  };
}
