{
  lib,
  inputs,
  rootPath,
  ...
}:
{
  flake-file.inputs.pkgs-by-name-for-flake-parts.url = "github:drupol/pkgs-by-name-for-flake-parts";

  imports = lib.optional (
    inputs ? pkgs-by-name-for-flake-parts
  ) inputs.pkgs-by-name-for-flake-parts.flakeModule;

  perSystem =
    { system, ... }:
    lib.optionalAttrs (inputs ? pkgs-by-name-for-flake-parts) {
      # Consume local packages through the pkgs attribute using custom overlay
      _module.args.pkgs = import inputs.nixpkgs {
        inherit system;
        overlays = [
          (final: prev: {
            # Inject nix-update-script's --flake option here so packages stay nixpkgs-compatible
            nix-update-script =
              {
                attrPath ? null,
                extraArgs ? [ ],
              }:
              prev.nix-update-script {
                inherit attrPath;
                extraArgs =
                  if builtins.elem "--flake" extraArgs || builtins.elem "-F" extraArgs then
                    extraArgs
                  else
                    [ "--flake" ] ++ extraArgs;
              };
          })
        ];
      };

      pkgsDirectory = rootPath + /pkgs/by-name;
      # Incompatible packages will be filtered out of the flake's packages attrset
      pkgsFilterByPlatforms = true;
    };
}
