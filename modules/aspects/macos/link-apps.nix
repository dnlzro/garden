{ aspectPath, lib, ... }:
let
  description = ''
    Symlinks Home Manager's apps into `~/Applications/Home Manager Apps`
    instead of copying them, to save space.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeDarwin = {
      targets.darwin = {
        copyApps.enable = false;
        linkApps.enable = true;
      };
    };
  };
}
