{ aspectPath, lib, ... }:
let
  description = ''
    Touch ID for sudo.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    darwin = {
      security.pam.services.sudo_local.touchIdAuth = true;
    };
  };
}
