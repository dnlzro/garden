# Imports every module under a `modules` directory: file-based aspects under
# `aspects/` (following https://github.com/denful/den/discussions/685), and
# everything else as is. Used for this flake (see /outputs.nix) and for
# pleasance (see ./pleasance.nix).
#
# Aspects derive their name from their path:
#
#   { aspectPath, lib, ... }: {
#     den.aspects = lib.setAttrByPath aspectPath {
#       homeManager = { ... };
#     };
#   }
{ lib, import-tree }:
{ dir }:
let
  aspectsDir = dir + "/aspects";

  absolutePrefix = toString aspectsDir + "/";
  wrapAspectModules =
    module:
    let
      # Only used for attribute names, which can't refer to store paths (as
      # they do when `dir` is an input's path)
      relativePath = builtins.unsafeDiscardStringContext (
        lib.removePrefix absolutePrefix (toString module)
      );
      cleanPath = lib.removeSuffix ".nix" relativePath;
      rawSegments = lib.splitString "/" cleanPath;
      aspectPath = if lib.last rawSegments == "default" then lib.init rawSegments else rawSegments;
      imported = import module;
    in
    if builtins.isFunction imported then
      lib.setFunctionArgs (args: imported (args // { inherit aspectPath; })) (
        removeAttrs (builtins.functionArgs imported) [ "aspectPath" ]
      )
    else
      imported;
in
lib.optional (builtins.pathExists aspectsDir) ((import-tree.map wrapAspectModules) aspectsDir)
++ lib.optional (builtins.pathExists dir) (import-tree.filterNot (lib.hasPrefix "/aspects/") dir)
