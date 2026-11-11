{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      { config, ... }:
      {
        programs.starship = {
          enable = true;
          enableTransience = true;
          enableFishIntegration = config.programs.fish.enable;
        };

        xdg.configFile."starship.toml" = config.lib.file.mkRelativeSymlink ./starship.toml;
      };
  };
}
