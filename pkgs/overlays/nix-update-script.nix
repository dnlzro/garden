# Inject nix-update-script's --flake option here so it applies to _all_ local
# packages. This allows packages stay nixpkgs-compatible, since they don't need
# to specify --flake themselves.
final: _prev: {
  nix-update-script =
    {
      attrPath ? null,
      extraArgs ? [ ],
    }:
    [ (final.lib.getExe final.nix-update) ]
    ++ final.lib.optional (
      !(builtins.elem "--flake" extraArgs || builtins.elem "-F" extraArgs)
    ) "--flake"
    ++ extraArgs
    ++ final.lib.optional (attrPath != null) attrPath;
}
