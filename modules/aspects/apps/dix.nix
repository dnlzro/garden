{ aspectPath, lib, ... }:
let
  description = ''
    Let `nh os switch --target-host` show a package diff for this host. When
    the host's current system isn't in the local Nix store, nh runs dix on the
    host to read it.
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
