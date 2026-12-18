# Pleasance adds the font (see modules/meta/pleasance.nix)
{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
  };
}
