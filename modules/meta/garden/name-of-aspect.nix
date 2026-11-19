# Derive an aspect's path (e.g., `apps.gram`) for use in error messages
#
# NOTE: Uses the same logic as den's hasAspect refKey; see
# https://github.com/denful/den/blob/2527e4d234cc4b0a85cdf8de1d60a28a00c44d5e/nix/lib/aspects/has-aspect.nix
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
