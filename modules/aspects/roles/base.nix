{ den, ... }:
let
  description = ''
    What nearly every host needs: Nix settings (core.nix) and nixpkgs
    (core.nixpkgs).
  '';
in
{
  den.aspects.roles.base = {
    inherit description;

    includes = with den.aspects; [
      core.nix
      core.nixpkgs
    ];
  };
}
