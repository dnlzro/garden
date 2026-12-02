{ aspectPath, lib, ... }:
let
  description = ''
    direnv with nix-direnv, for per-project environments. Its files are ignored by
    git.
  '';
in
{
  flake-file.inputs.nix-direnv.url = "github:nix-community/nix-direnv";

  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager = { config, inputs', ... }: {
      programs = {
        direnv = {
          enable = true;
          silent = true;

          enableFishIntegration = config.programs.fish.enable;

          nix-direnv = {
            enable = true;
            package = inputs'.nix-direnv.packages.default;
          };
        };

        git.ignores = [
          ".direnv/"
          ".envrc"
        ];
      };
    };
  };
}
