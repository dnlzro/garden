{
  den.aspects.apps.ai.t3code = {
    description = ''
      T3 Code, a desktop app for coding agents. Its settings are linked in
      place, and auto-updates and telemetry are turned off.
    '';

    homeManager =
      { config, self', ... }:
      {
        home.packages = [ self'.packages.t3code-beta-bin ];

        launchd.envVariables = {
          T3CODE_DISABLE_AUTO_UPDATE = "true";
          # See https://github.com/pingdotgg/t3code/blob/main/docs/user/telemetry.md
          T3CODE_TELEMETRY_ENABLED = "false";
        };

        home.file.".t3/userdata/settings.json" = config.lib.file.mkSymlink ./settings.json;
      };
  };
}
