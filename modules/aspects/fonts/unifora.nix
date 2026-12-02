{ aspectPath, lib, ... }:
let
  description = ''
    Unifora, an interface typeface. It isn't freely licensed, so its files live
    in pleasance, which installs them. Without pleasance, this does nothing.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;
  };
}
