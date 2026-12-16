{
  aspectPath,
  config,
  lib,
  ...
}:
let
  sharedOverlays = builtins.attrValues config.flake.overlays;
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    os =
      { options, ... }:
      {
        config = {
          nixpkgs = {
            overlays = sharedOverlays;
          };
        }
        # Den only imports the Home Manager module on hosts with a homeManager
        # user
        // lib.optionalAttrs (options ? home-manager) {
          home-manager.useGlobalPkgs = lib.mkDefault true;
        };
      };
  };
}
