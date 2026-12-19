{
  den.aspects.apps.mole = {
    description = ''
      Mole, for cleaning up and checking on a Mac from the terminal.
    '';

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [ pkgs.mole-cleaner ];
      };
  };
}
