{
  den.aspects.apps.shell.starship = {
    homeManager =
      { config, ... }:
      {
        programs.starship = {
          enable = true;
          enableTransience = true;
          enableFishIntegration = config.programs.fish.enable;
        };

        xdg.configFile."starship.toml" = config.lib.file.mkSymlink ./starship.toml;
      };
  };
}
