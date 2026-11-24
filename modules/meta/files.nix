{ lib, inputs, ... }:
{
  flake-file.inputs.files.url = "github:sini/files";

  imports = lib.optional (inputs ? files) inputs.files.flakeModules.default;

  perSystem =
    { config, ... }:
    lib.optionalAttrs (inputs ? files) {
      # Adds the write-files and diff-files apps
      files.generateApp = true;

      devshells.default.commands = [
        {
          package = config.files.writer.drv;
          help = "Write the files generated from Nix";
        }
      ];
    };
}
