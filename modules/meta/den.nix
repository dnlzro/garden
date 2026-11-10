{ lib, inputs, ... }: {
  flake-file.inputs.den.url = "github:denful/den";

  imports = lib.optional (inputs ? den) inputs.den.flakeModule;
}
