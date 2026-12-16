# Imports every module under `dir`. Modules under `aspects/` are file-based
# aspects (following https://github.com/denful/den/discussions/685): each one
# gets its path below `aspects/` as `aspectPath`, and names itself with it:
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
