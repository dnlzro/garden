{
  aspectPath,
  lib,
  inputs,
  ...
}:
let
  description = ''
    Pared, which chooses which of macOS's AI features to keep. Every feature is
    turned off unless an option here turns it back on.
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
          # Disable all AI features by default (can still be overridden by
          # specific options)
          defaultState = false;
          package = inputs'.pared.packages.default;
        };
      };
  };
}
