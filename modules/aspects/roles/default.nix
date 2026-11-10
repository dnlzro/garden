{ den, ... }: {
  den.aspects.roles.default = {
    includes = with den.aspects; [
      core.nix
      core.nixpkgs
    ];
  };
}
