{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
  };
}
