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
#
# With a `namespace`, each aspect is defined under it instead, and included by
# the aspect at its own path. For example, with `namespace = "pleasance"`,
# `apps/foo.nix` defines `den.aspects.pleasance.apps.foo`, which
# `den.aspects.apps.foo` includes.
#
# NOTE: The namespace works around a Den bug: when an aspect nested more than
# one level deep (e.g., `apps.browsers.zen`) is defined in several files, the
# same class key (e.g., `homeManager`) from each isn't merged, so only the last
# one is kept. Lists like `includes` are concatenated, so they're unaffected.
# See https://github.com/denful/den/issues/806.
{ lib, import-tree }:
{
  dir,
  namespace ? null,
}:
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

      withAspectPath =
        aspectPath:
        if builtins.isFunction imported then
          lib.setFunctionArgs (args: imported (args // { inherit aspectPath; })) (
            removeAttrs (builtins.functionArgs imported) [ "aspectPath" ]
          )
        else
          imported;

      namespacedPath = [ namespace ] ++ aspectPath;
    in
    if namespace == null then
      withAspectPath aspectPath
    else
      { den, ... }:
      {
        imports = [ (withAspectPath namespacedPath) ];
        den.aspects = lib.setAttrByPath aspectPath {
          includes = [ (lib.getAttrFromPath namespacedPath den.aspects) ];
        };
      };
in
lib.optional (builtins.pathExists aspectsDir) ((import-tree.map wrapAspectModules) aspectsDir)
++ lib.optional (builtins.pathExists dir) (import-tree.filterNot (lib.hasPrefix "/aspects/") dir)
