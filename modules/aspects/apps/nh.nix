{
  den.aspects.apps.nh = {
    homeManager =
      { config, ... }:
      {
        programs.nh = {
          enable = true;
          flake = config.home.flakeDirectory;
        };
      };
  };
}
