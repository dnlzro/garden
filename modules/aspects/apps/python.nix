{
  den.aspects.apps.python = {
    description = ''
      Python 3, as `python3` and `python`, with only the standard library.
    '';

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [ pkgs.python3 ];
      };
  };
}
