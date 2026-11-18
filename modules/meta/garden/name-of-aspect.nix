# An aspect's path, for error messages (e.g. "apps.gram").
#
# Same logic as den's hasAspect refKey (nix/lib/aspects/has-aspect.nix): named
# aspects use meta.aspect-chain + name; nested ones (den.aspects.apps.gram)
# only carry den's internal __aspectChain, so fall back if that disappears.
{ lib, ... }:
{
  garden.lib.nameOfAspect =
    aspect:
    let
      chain = aspect.meta.aspect-chain or null;
    in
    lib.concatStringsSep "." (
      if aspect ? name then
        (if chain == null then [ ] else chain) ++ [ aspect.name ]
      else
        aspect.__aspectChain or [ "<anon>" ]
    );
}
