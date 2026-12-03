{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      { config, ... }:
      {
        programs.nh = {
          enable = true;
          # Lets `nh {os,darwin} switch` run without specifying a path
          flake = config.home.flakeDirectory;
        };
      };
  };
}
