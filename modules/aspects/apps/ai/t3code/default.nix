{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager = { pkgs, config, ... }: {
      home.packages = [ pkgs.local.t3code-beta-bin ];

      # TODO: Use https://github.com/pingdotgg/t3code/blob/main/docs/user/managed-policy.md
      # to configure settings
      home.file.".t3/userdata/settings.json" = config.lib.file.mkRelativeSymlink ./settings.json;

      # A GUI app launched via Finder/Spotlight/Dock does not inherit shell env,
      # so we must export into the login session (yuck)
      launchd.agents.t3code-disable-auto-update = {
        enable = true;
        config = {
          ProgramArguments = [
            "/bin/launchctl"
            "setenv"
            "T3CODE_DISABLE_AUTO_UPDATE"
            "true"
          ];
          RunAtLoad = true;
        };
      };
    };
  };
}
