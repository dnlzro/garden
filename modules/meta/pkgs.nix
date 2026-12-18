{
  lib,
  inputs,
  rootPath,
  ...
}:
let
  overlaysDirectory = rootPath + /pkgs/overlays;
  overlays =
    lib.mapAttrs'
      (
        name: _: lib.nameValuePair (lib.removeSuffix ".nix" name) (import (overlaysDirectory + "/${name}"))
      )
      (
        lib.filterAttrs (
          name: type:
          (type == "regular" && lib.hasSuffix ".nix" name)
          || (type == "directory" && builtins.pathExists (overlaysDirectory + "/${name}/default.nix"))
        ) (builtins.readDir overlaysDirectory)
      );
in
{
  flake-file.inputs.pkgs-by-name-for-flake-parts.url = "github:drupol/pkgs-by-name-for-flake-parts";

  imports = lib.optional (
    inputs ? pkgs-by-name-for-flake-parts
  ) inputs.pkgs-by-name-for-flake-parts.flakeModule;

  garden.optionalInputs.pkgs-by-name-for-flake-parts.leavesOut = [ "the packages in /pkgs/by-name" ];

  # NOTE: Overlays are also applied to every host's nixpkgs; see
  # modules/aspects/core/nixpkgs.nix
  flake = { inherit overlays; };

  perSystem =
    { system, ... }:
    lib.optionalAttrs (inputs ? pkgs-by-name-for-flake-parts) {
      _module.args.pkgs = import inputs.nixpkgs {
        inherit system;
        overlays = builtins.attrValues overlays;
        config.allowUnfree = true;
      };

      pkgsDirectory = rootPath + /pkgs/by-name;
      pkgsFilterByPlatforms = true;
    };
}
