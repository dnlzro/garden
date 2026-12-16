{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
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
