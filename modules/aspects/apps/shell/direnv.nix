{ inputs, ... }:
{
  flake-file.inputs.nix-direnv.url = "github:nix-community/nix-direnv";

  den.aspects.apps.shell.direnv = {
    description = ''
      direnv, with nix-direnv, so a project's dev shell loads when you `cd`
      into it, and stays cached. It's quiet about it, and Git ignores `.envrc`
      and `.direnv`.
    '';

    homeManager =
      { config, pkgs, ... }:
      {
        programs = {
          direnv = {
            enable = true;

            # Hide routine loading/export/cached-shell noise while still showing
            # nix-direnv cache renewals, invalidations, and failures (errors
            # bypass log_filter and are always shown).
            config.global.log_filter = "^nix-direnv: (Renew|cache |Evaluating|Fallback)";

            enableFishIntegration = config.programs.fish.enable;

            nix-direnv = {
              enable = true;
              package = pkgs.callPackage inputs.nix-direnv { };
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
