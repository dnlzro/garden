{ aspectPath, lib, ... }:
let
  description = ''
    Let `nh os switch --target-host` show a package diff for this host. nh runs
    dix on the target to diff against its current system.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    nixos =
      { pkgs, ... }:
      {
        environment.systemPackages = [ pkgs.dix ];
      };
  };
}
