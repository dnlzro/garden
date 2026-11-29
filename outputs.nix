inputs:
let
  inherit (inputs.nixpkgs) lib;

  importModules = import ./modules/meta/_import-modules.nix {
    inherit lib;
    inherit (inputs) import-tree;
  };
in
inputs.flake-parts.lib.mkFlake { inherit inputs; } {
  imports = importModules { dir = ./modules; };
}
