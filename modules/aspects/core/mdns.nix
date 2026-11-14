# Make host reachable as <hostname>.local on the LAN
{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
    nixos.services.avahi = {
      enable = true;
      nssmdns4 = true;
      settings.publish = {
        disable-publishing = false;
        publish-addresses = true;
      };
    };
  };
}
