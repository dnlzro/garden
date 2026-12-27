{ lib, inputs, ... }: {
  flake-file.inputs.devshell.url = "github:numtide/devshell";

  imports = [
    (
      if inputs ? devshell then
        inputs.devshell.flakeModule
      else
        # Takes the dev shell settings that other modules make, so they don't
        # each need to guard on devshell too
        {
          perSystem.options.devshells = lib.mkOption {
            type = lib.types.lazyAttrsOf lib.types.anything;
            default = { };
            internal = true;
          };
        }
    )
  ];

  garden.optionalInputs.devshell.leavesOut = [ "the dev shell" ];

  perSystem =
    { pkgs, ... }:
    {
      devshells = {
        default = {
          devshell.packages = with pkgs; [
            nixd
            nh
          ];

          commands = [
            {
              name = "check";
              help = "Run nix flake check";
              command = ''exec nix flake check "$@"'';
            }
            {
              name = "fmt";
              help = "Format all files";
              command = ''exec nix fmt "$@"'';
            }
            {
              name = "write-flake";
              help = "Regenerate flake.nix from flake-file.inputs";
              command = ''exec nix run .#write-flake -- "$@"'';
            }
          ];
        };
      };
    };
}
