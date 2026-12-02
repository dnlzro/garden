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

        # Programs that only use the XDG directories when told to, including some
        # that aren't installed yet, so they start out there
        home.sessionVariables = {
          # Go defaults to ~/go for its workspace and module cache
          GOPATH = "${dataHome}/go";

          # Rust
          CARGO_HOME = "${dataHome}/cargo";
          RUSTUP_HOME = "${dataHome}/rustup";

          # Node and npm
          NODE_REPL_HISTORY = "${stateHome}/node_repl_history";
          NPM_CONFIG_CACHE = "${cacheHome}/npm";
          NPM_CONFIG_USERCONFIG = "${configHome}/npm/npmrc";

          # Python 3.13 and later
          PYTHON_HISTORY = "${stateHome}/python_history";

          SQLITE_HISTORY = "${stateHome}/sqlite_history";
          DOCKER_CONFIG = "${configHome}/docker";
        };
      };
  };
}
