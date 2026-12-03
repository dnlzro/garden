{ den, ... }:
{
  den.aspects.roles.base = {
    includes = with den.aspects; [
      core.nix
      core.nixpkgs
    ];
  };
}
