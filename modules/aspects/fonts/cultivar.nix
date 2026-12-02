{ aspectPath, lib, ... }:
let
  description = ''
    Cultivar, a typeface made for developers.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager = { self', ... }: { home.packages = [ self'.packages.cultivar ]; };
  };
}
