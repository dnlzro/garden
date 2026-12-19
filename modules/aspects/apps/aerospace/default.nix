{
  den.aspects.apps.aerospace = {
    description = ''
      AeroSpace, a tiling window manager for macOS, started at sign-in. Its
      config is `aerospace.toml`, linked in place so you can edit it without a
      rebuild.
    '';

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
