{ aspectPath, lib, ... }:
let
  description = ''
    Keep app-owned files in the XDG base directories instead of in dotfiles
    scattered across the home directory.

    To find new offenders, run `nix run nixpkgs#xdg-ninja`.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager =
      { config, ... }:
      let
        inherit (config.xdg)
          cacheHome
          configHome
          dataHome
          stateHome
          ;
      in
      {
        xdg.enable = true;

        # For Home Manager modules that support both a dotfile and an XDG
        # location, pick the XDG one
        home.preferXdgDirectories = true;

        home.sessionVariables = {
          # TODO: Set environment variables for programs that by default don't
          # respect XDG specifications
        };
      };
  };
}
