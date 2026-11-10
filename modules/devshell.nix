{ lib, inputs, ... }: {
  flake-file.inputs.devshell.url = "github:numtide/devshell";

  imports = lib.optional (inputs ? devshell) inputs.devshell.flakeModule;

  perSystem =
    { pkgs, ... }:
    lib.optionalAttrs (inputs ? devshell) {
      devshells = {
        default.devshell = {
          packages = with pkgs; [
            nixd
            nh
          ];
        };
      };
    };
}
