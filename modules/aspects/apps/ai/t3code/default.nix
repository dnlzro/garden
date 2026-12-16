{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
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
