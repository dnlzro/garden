{ aspectPath, lib, ... }:
let
  description = ''
    Make a NixOS host reachable as `<hostname>.local` on the LAN, and let it
    resolve other hosts' `.local` names.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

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
