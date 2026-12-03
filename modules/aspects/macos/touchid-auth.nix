{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
    darwin = {
      security.pam.services.sudo_local.touchIdAuth = true;
    };
  };
}
