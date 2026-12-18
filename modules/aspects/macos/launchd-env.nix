{ aspectPath, lib, ... }:
let
  description = ''
    Sets environment variables in your launchd session, so GUI apps launched
    from Finder, Spotlight, or the Dock see them. Your shell environment
    doesn't reach those apps.

    This is a per-user, Home Manager equivalent of nix-darwin's
    `launchd.user.envVariables`, which needs `system.primaryUser` set. This
    aspect doesn't.

    Configure in the `homeManager` block of an aspect:

       launchd.envVariables = {
         FOO_TELEMETRY = "false";
         FOO_PATH = [ "/a" "/b" ]; # Lists are joined with ":"
       };

    Every `home.sessionVariables` entry is copied here too, so GUI apps see the
    same environment as shells. Entries that contain `$` are skipped, since
    launchd doesn't expand shell syntax.

    A launchd agent runs `launchctl setenv` for each variable at login. Home
    Manager reloads the agent when the variables change, so it runs again then.

    Removing a variable doesn't unset it in the current session. It stays until
    you log out or reboot, or run `launchctl unsetenv NAME`.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    # Declared on every host, so aspects can set variables without checking
    # whether they're on a Darwin host.
    homeManager =
      { lib, ... }:
      {
        options.launchd.envVariables = lib.mkOption {
          type = with lib.types; attrsOf (either str (listOf str));
          default = { };
          example = {
            LANG = "nl_NL.UTF-8";
          };
          description = ''
            Environment variables to set in your launchd session. A list value
            is joined with ":".
          '';
          apply = lib.mapAttrs (_: v: if lib.isList v then lib.concatStringsSep ":" v else v);
        };
      };

    homeDarwin =
      { config, lib, ... }:
      let
        cfg = config.launchd.envVariables;

        sessionVariables = lib.filterAttrs (_: v: !lib.hasInfix "$" v) (
          lib.mapAttrs (_: toString) config.home.sessionVariables
        );
      in
      {
        config = lib.mkMerge [
          {
            launchd.envVariables = lib.mapAttrs (_: lib.mkDefault) sessionVariables;
          }

          (lib.mkIf (cfg != { }) {
            launchd.agents.setenv = {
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
                    ) cfg
                  ))
                ];
                RunAtLoad = true;
              };
            };
          })
        ];
      };
  };
}
