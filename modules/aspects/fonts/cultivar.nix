{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager = { self', ... }: { home.packages = [ self'.packages.cultivar ]; };
  };
}
