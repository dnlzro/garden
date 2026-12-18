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
        home.preferXdgDirectories = true;

        # TODO: Consider making a Den attribute for this
        home.sessionVariables = {
          GOPATH = "${dataHome}/go";

          CARGO_HOME = "${dataHome}/cargo";
          RUSTUP_HOME = "${dataHome}/rustup";

          NODE_REPL_HISTORY = "${stateHome}/node_repl_history";
          NPM_CONFIG_CACHE = "${cacheHome}/npm";
          NPM_CONFIG_USERCONFIG = "${configHome}/npm/npmrc";

          PYTHON_HISTORY = "${stateHome}/python_history";

          SQLITE_HISTORY = "${stateHome}/sqlite_history";
          DOCKER_CONFIG = "${configHome}/docker";
        };
      };
  };
}
