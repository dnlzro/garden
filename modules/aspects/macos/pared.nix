{
  aspectPath,
  lib,
  inputs,
  ...
}:
let
  description = ''
    Installs Pared, which chooses which of macOS's AI features to keep. Every
    feature is off unless you turn it back on with
    `programs.pared.features.<name> = true`.
  '';
in
{
  flake-file.inputs.pared = {
    url = "github:4evy/pared";
    # Keep pared on its own nixpkgs so ours doesn't trigger rebuilds
    inputs.nixpkgs.autoFollow = false;
  };

  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeDarwin =
      { inputs', ... }:
      {
        imports = [ inputs.pared.homeManagerModules.default ];
        programs.pared = {
          enable = true;
          defaultState = false;
          package = inputs'.pared.packages.default;
        };
      };
  };
}
