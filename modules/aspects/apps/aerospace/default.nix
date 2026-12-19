{
  den.aspects.apps.aerospace = {
    homeManager =
      { config, ... }:
      {
        programs.aerospace = {
          enable = true;
          launchd.enable = true;
        };

        xdg.configFile."aerospace/aerospace.toml" = config.lib.file.mkSymlink ./aerospace.toml;
      };
  };
}
