# Entering the devshell links the generated config to .pre-commit-config.yaml
# and installs the hooks.
{ lib, inputs, ... }: {
  flake-file.inputs.git-hooks-nix.url = "github:cachix/git-hooks.nix";

  imports = lib.optional (inputs ? git-hooks-nix) inputs.git-hooks-nix.flakeModule;

  garden.optionalInputs.git-hooks-nix.leavesOut = [ "the pre-commit hook" ];

  perSystem =
    { config, pkgs, ... }:
    lib.optionalAttrs (inputs ? git-hooks-nix) {
      checks.only-flake-check-hook =
        let
          enabled = lib.attrNames (lib.filterAttrs (_: hook: hook.enable) config.pre-commit.settings.hooks);
        in
        lib.throwIf (enabled != [ "flake-check" ])
          "git-hooks: enable only the flake-check hook, and put other checks in `nix flake check` (enabled: ${lib.concatStringsSep ", " enabled})"
          pkgs.emptyFile;

      pre-commit = {
        # The only hook runs the flake's checks, so adding the hooks to them
        # would make them run themselves.
        check.enable = false;

        settings = {
          default_stages = [ "pre-push" ];

          hooks.flake-check = {
            enable = true;
            name = "flake checks";
            # The same checks as `nix flake check`, which iets hands to the real
            # Nix. CI still runs that, for the outputs that aren't checks.
            entry = "iets build .#checks";
            pass_filenames = false;
            always_run = true;
          };
        };
      };

      devshells.default.devshell.startup.git-hooks.text = config.pre-commit.installationScript;
    };
}
