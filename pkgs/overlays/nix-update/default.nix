# Nix 2.35 stopped copying the flake into the store on `nix flake metadata`,
# so the path nix-update reads from it may not exist. `nix flake prefetch`
# reports the same path and actually copies it there.
#
# See https://github.com/Mic92/nix-update/issues/687.
#
# Drop once nix-update fixes this upstream.
_final: prev: {
  nix-update = prev.nix-update.overridePythonAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./flake-prefetch.patch ];
  });
}
