{
  den.aspects.apps.mole = {
    homeManager =
      { pkgs, ... }:
      {
        home.packages = [ pkgs.mole-cleaner ];
      };
  };
}
