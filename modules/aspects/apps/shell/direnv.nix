{
  flake-file.inputs.nix-direnv.url = "github:nix-community/nix-direnv";

  den.aspects.apps.shell.direnv = {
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
