{
  flake-file.inputs.nix-direnv.url = "github:nix-community/nix-direnv";

  den.aspects.apps.shell.direnv = {
    description = ''
      direnv, with nix-direnv, so a project's dev shell loads when you `cd`
      into it, and stays cached. It's quiet about it, and Git ignores `.envrc`
      and `.direnv`.
    '';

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
