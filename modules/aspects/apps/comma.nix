{
  aspectPath,
  lib,
  inputs,
  ...
}:
{
  # Provides a prebuilt nix-index database, so `comma` doesn't need to index
  # nixpkgs locally before it can find programs
  flake-file.inputs.nix-index-database.url = "github:nix-community/nix-index-database";

  den.aspects = lib.setAttrByPath aspectPath {
    homeManager = {
      imports = [ inputs.nix-index-database.homeModules.default ];

      programs.nix-index-database.comma.enable = true;
    };
  };
}
