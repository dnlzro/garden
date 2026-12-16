# Mirrors how Den's `hasAspect` names an aspect (`refKey`), joined with `.`
# instead of `/`, and without the context suffix:
# https://github.com/denful/den/blob/712c5ceefd29954a5068817c64b5ccf2c655f041/nix/lib/aspects/has-aspect.nix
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
