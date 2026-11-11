{ dprint-plugins }:
dprint-plugins.mkDprintPlugin {
  pname = "dprint-plugin-shuck";
  version = "0.2.5";
  url = "https://plugins.dprint.dev/shuck-0.2.5.wasm";
  hash = "sha256-jBuknTuIyKUCB0IRsM60VuRabvu2JBdGWsH7q2rHgWA=";
  description = "Shell script formatter (shuck-formatter) as a dprint Wasm plugin";
  updateUrl = "https://plugins.dprint.dev/dprint/shuck/latest.json";
  initConfig = {
    configKey = "shuck";
    configExcludes = [ ];
    fileExtensions = [
      "sh"
      "bash"
      "zsh"
      "ksh"
      "mksh"
      "dash"
      "bats"
    ];
    fileNames = [
      ".envrc"
      ".bashrc"
      ".bash_profile"
      ".bash_aliases"
      ".bash_login"
      ".bash_logout"
      ".profile"
      ".zshrc"
      ".zshenv"
      ".zprofile"
      ".zlogin"
      ".zlogout"
    ];
  };
  maintainers = [ ];
}
