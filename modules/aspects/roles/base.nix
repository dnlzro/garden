{ den, ... }:
{
  den.aspects.roles.base = {
    includes = with den.aspects; [
      core.facter
      core.nix
      core.nixpkgs
    ];
  };
}
