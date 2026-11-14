{
  aspectPath,
  config,
  lib,
  ...
}:
let
  # Shared with the flake's own package set (modules/meta/pkgs.nix)
  sharedOverlays = builtins.attrValues config.flake.overlays;
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    os =
      { self', options, ... }:
      {
        config = {
          nixpkgs = {
            config.allowUnfree = true;
            # Provide this flake's packages as pkgs.local, plus the shared
            # overlays
            overlays = [ (_: _: { local = self'.packages; }) ] ++ sharedOverlays;
          };
        }
        # Only set when the home-manager module is imported (i.e. the host has a
        # homeManager user); otherwise, the option doesn't exist, so evaluation
        # would fail
        // lib.optionalAttrs (options ? home-manager) {
          home-manager.useGlobalPkgs = lib.mkDefault true;
        };
      };
  };
}
