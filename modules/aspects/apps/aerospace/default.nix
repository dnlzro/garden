{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      { config, ... }:
      {
        programs.aerospace = {
          enable = true;
          # Runs AeroSpace as a Home Manager launchd agent, so the plist
          # points at the current store path. `settings` stays empty so the
          # module doesn't generate a config; ours is symlinked below.
          launchd.enable = true;
        };

        # AeroSpace hot-reloads this on save (`auto-reload-config = true`)
        xdg.configFile."aerospace/aerospace.toml" = config.lib.file.mkSymlink ./aerospace.toml;
      };
  };
}
