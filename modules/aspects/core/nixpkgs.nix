{
  aspectPath,
  config,
  lib,
  ...
}:
let

  # Shared with the flake's own package set (see modules/meta/pkgs.nix)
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
        # Only set when the home-manager module is imported (i.e., when the host
        # has a homeManager user); otherwise, the option doesn't exist, so
        # evaluation would fail
        // lib.optionalAttrs (options ? home-manager) {
          home-manager.useGlobalPkgs = lib.mkDefault true;
        };
      };
  };
}
