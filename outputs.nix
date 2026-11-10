# File-based aspects, following https://github.com/denful/den/discussions/685
#
# Allows aspects to derive their name from their path:
#
#   { aspectPath, lib, ... }: {
#     den.aspects = lib.setAttrByPath aspectPath {
#       homeManager = { ... };
#     };
#   }
#
inputs:
let
  inherit (inputs.nixpkgs) lib;

  modulesDir = ./modules;
  apsectsDir = modulesDir + /aspects;

  absolutePrefix = toString apsectsDir + "/";
  wrapAspectModules =
    module:
    let
      relativePath = lib.removePrefix absolutePrefix (toString module);
      cleanPath = lib.removeSuffix ".nix" relativePath;
      rawSegments = lib.splitString "/" cleanPath;
      aspectPath = if lib.last rawSegments == "default" then lib.init rawSegments else rawSegments;
      imported = import module;
    in
    # TODO: Look into simplifying this
    if builtins.isFunction imported then
      lib.setFunctionArgs (args: imported (args // { inherit aspectPath; })) (
        removeAttrs (builtins.functionArgs imported) [ "aspectPath" ]
      )
    else
      imported;
in
inputs.flake-parts.lib.mkFlake { inherit inputs; } {
  imports = [
    # Wrap aspect modules separately
    ((inputs.import-tree.map wrapAspectModules) apsectsDir)
    # Import the rest as normal
    (inputs.import-tree.filterNot (lib.hasPrefix "/aspects/") modulesDir)
  ];
}
