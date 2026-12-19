{
  config,
  lib,
  ...
}:
let
  sharedOverlays = builtins.attrValues config.flake.overlays;
in
{
  den.aspects.core.nixpkgs = {
    description = ''
      Applies this flake's overlays to nixpkgs on every host, and has Home
      Manager use the host's nixpkgs instead of its own.
    '';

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
