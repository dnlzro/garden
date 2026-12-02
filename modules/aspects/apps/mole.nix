{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      { pkgs, ... }:
      {
        home.packages = [ pkgs.mole-cleaner ];
      };
  };
}
