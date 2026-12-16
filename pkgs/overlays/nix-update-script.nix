# Adds `--flake` to every `nix-update-script` call, so the packages here can
# call it without `--flake`, the same way nixpkgs packages do.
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
