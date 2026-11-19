{
  aspectPath,
  lib,
  inputs,
  ...
}:
{
  flake-file.inputs.pared.url = "github:4evy/pared";

  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      { pkgs, ... }:
      {
        imports = [ inputs.pared.homeManagerModules.default ];
        programs.pared = {
          enable = true;
          # Disable all AI features by default (can still be overridden by
          # specific options)
          defaultState = false;
          package = pkgs.local.pared-bin;
        };
      };
  };
}
