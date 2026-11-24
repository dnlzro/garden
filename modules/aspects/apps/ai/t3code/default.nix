{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    darwin = {
      # Sets these in the launchd session, so GUI apps launched via
      # Finder/Spotlight/Dock see them (shell env doesn't reach those)
      launchd.user.envVariables = {
        T3CODE_DISABLE_AUTO_UPDATE = "true";
        # Opt out of product usage telemetry (PostHog). See
        # https://github.com/pingdotgg/t3code/blob/main/docs/user/telemetry.md
        T3CODE_TELEMETRY_ENABLED = "false";
      };
    };

    homeManager = { pkgs, config, ... }: {
      home.packages = [ pkgs.local.t3code-beta-bin ];

      # TODO: Use https://github.com/pingdotgg/t3code/blob/main/docs/user/managed-policy.md
      # to configure settings
      home.file.".t3/userdata/settings.json" = config.lib.file.mkSymlink ./settings.json;
    };
  };
}
