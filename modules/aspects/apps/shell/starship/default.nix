{
  den.aspects.apps.shell.starship = {
    description = ''
      Starship, a shell prompt, with a transient prompt. Its config is linked
      in place so you can edit it without a rebuild.
    '';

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
