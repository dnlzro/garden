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
      { self', options, ... }:
      {
        config = {
          # NOTE: Unfree packages aren't allowed globally. Each aspect allows its
          # own with `den.batteries.unfree` (e.g., see apps.obsidian).
          nixpkgs = {
            # Provide shared overlays, plus this flake's packages as pkgs.local
            overlays = [ (_: _: { local = self'.packages; }) ] ++ sharedOverlays;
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
