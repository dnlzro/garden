{ den, ... }:
{
  den.aspects.roles.base = {
    description = ''
      The Base role, which nearly every host includes: Nix's own settings,
      a faster evaluator (iets), nixpkgs with this flake's overlays, and hardware
      detection on NixOS.
    '';

    includes = with den.aspects; [
      core.facter
      core.iets
      core.nix
      core.nixpkgs
    ];
  };
}
