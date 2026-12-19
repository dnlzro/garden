{
  inputs,
  ...
}:
{
  # Provide a prebuilt nix-index database, so `comma` doesn't need to index
  # nixpkgs locally before it can find programs
  flake-file.inputs.nix-index-database.url = "github:nix-community/nix-index-database";

  den.aspects.apps.comma = {
    description = ''
      comma, which runs a program from nixpkgs without installing it, like
      `, cowsay hi`. It comes with a prebuilt nix-index database, so it doesn't
      have to index nixpkgs first, and `, -s` opens your own shell, even on
      macOS.
    '';

    homeManager =
      { pkgs, ... }:
      let
        # comma finds the shell for `, -s` by walking `/proc`, which macOS
        # doesn't have, so it always falls back to bash. Fall back to `$SHELL`
        # first instead.
        comma = pkgs.comma.overrideAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            substituteInPlace src/main.rs --replace-fail \
              '.unwrap_or("bash".into())' \
              '.or_else(|_| std::env::var("SHELL")).unwrap_or("bash".into())'
          '';
        });
        nix-index-database = import inputs.nix-index-database { inherit pkgs; };
      in
      {
        imports = [ inputs.nix-index-database.homeModules.default ];

        home.packages = [ (nix-index-database.comma-with-db.override { inherit comma; }) ];
      };
  };
}
