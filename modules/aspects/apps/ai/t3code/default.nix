{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      { pkgs, config, ... }:
      {
        home.packages = [ pkgs.local.t3code-beta-bin ];

        # Set environment variables using launchd so the GUI app sees them (not
        # just the wrapped CLI)
        launchd.envVariables = {
          T3CODE_DISABLE_AUTO_UPDATE = "true";
          # Opt out of product usage telemetry (PostHog). See
          # https://github.com/pingdotgg/t3code/blob/main/docs/user/telemetry.md
          T3CODE_TELEMETRY_ENABLED = "false";
        };

        # TODO: Use https://github.com/pingdotgg/t3code/blob/main/docs/user/managed-policy.md
        # to configure settings
        home.file.".t3/userdata/settings.json" = config.lib.file.mkSymlink ./settings.json;
      };
  };
}
