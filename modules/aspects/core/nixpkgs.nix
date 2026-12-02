{
  aspectPath,
  config,
  lib,
  ...
}:
let
  description = ''
    nixpkgs for every host: this flake's shared overlays, unfree packages allowed
    per aspect (with den.batteries.unfree), and Home Manager using the host's
    nixpkgs.
  '';

  # Shared with the flake's own package set (see modules/meta/pkgs.nix)
  sharedOverlays = builtins.attrValues config.flake.overlays;
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    os =
      { options, ... }:
      {
        config = {
          # NOTE: Unfree packages aren't allowed globally. Each aspect allows its
          # own with `den.batteries.unfree` (e.g., see apps.obsidian).
          nixpkgs = {
            # Provide shared overlays. This flake's own packages are reached
            # through `self'.packages` instead.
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
