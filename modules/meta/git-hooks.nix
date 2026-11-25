# Git hooks, run before pushing by `jj push` (see ../aspects/apps/jj.nix) or
# `git push`. Entering the devshell links the generated config to
# .pre-commit-config.yaml and installs the hooks.
{ lib, inputs, ... }: {
  flake-file.inputs.git-hooks-nix.url = "github:cachix/git-hooks.nix";

  imports = lib.optional (inputs ? git-hooks-nix) inputs.git-hooks-nix.flakeModule;

  perSystem =
    { config, ... }:
    lib.optionalAttrs (inputs ? git-hooks-nix) {
      pre-commit = {
        # > Whether to add a derivation to the flake checks. It will perform
        # > the pre-commit checks in nix flake check.
        #
        # The hooks run `nix flake check`, not the other way around, so there's no reason to have this enabled.
        check.enable = false;

        settings = {
          default_stages = [ "pre-push" ];

          # NOTE: This should be the only Git hook configured; i.e., anything
          # that you'd want to run during pre-push should probably also run
          # during `nix flake check`
          hooks.flake-check = {
            enable = true;
            name = "nix flake check";
            entry = "nix flake check";
            pass_filenames = false;
            always_run = true;
          };
        };
      };

      devshells.default.devshell.startup.git-hooks.text = config.pre-commit.installationScript;
    };
}
