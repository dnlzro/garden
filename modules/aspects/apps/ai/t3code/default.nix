{ aspectPath, lib, ... }:
let
  description = ''
    The T3 Code desktop app (beta), with auto-update and telemetry turned off, and
    its settings symlinked from ./settings.json.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager =
      { config, self', ... }:
      {
        home.packages = [ self'.packages.t3code-beta-bin ];

        # Set environment variables using launchd so the GUI app sees them (not
        # just the wrapped CLI)
        launchd.envVariables = {
          T3CODE_DISABLE_AUTO_UPDATE = "true";
          # Opt out of product usage telemetry (PostHog). See
          # https://github.com/pingdotgg/t3code/blob/main/docs/user/telemetry.md
          T3CODE_TELEMETRY_ENABLED = "false";
        };

        home.file.".t3/userdata/settings.json" = config.lib.file.mkSymlink ./settings.json;
      };
  };
}
