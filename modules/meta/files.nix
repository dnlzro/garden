{ lib, inputs, ... }:
{
  flake-file.inputs.files.url = "github:sini/files";

  imports = [
    (
      if inputs ? files then
        inputs.files.flakeModules.default
      else
        # Takes the files that other modules declare, so they don't each need to
        # guard on this input too
        {
          perSystem.options.files = lib.mkOption {
            type = lib.types.lazyAttrsOf lib.types.anything;
            default = { };
            internal = true;
          };
        }
    )
  ];

  garden.optionalInputs.files.leavesOut = [ "the files generated from Nix, like CI workflows" ];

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
