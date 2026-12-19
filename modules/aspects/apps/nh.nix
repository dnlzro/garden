{
  den.aspects.apps.nh = {
    description = ''
      nh, a nicer front end for switching to a new configuration, pointed at
      your flake's checkout (`home.flakeDirectory`).
    '';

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
