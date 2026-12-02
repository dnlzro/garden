{ aspectPath, lib, ... }:
let
  description = ''
    Mole, a CLI tool for cleaning up and optimizing macOS.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [ pkgs.mole-cleaner ];
      };
  };
}
