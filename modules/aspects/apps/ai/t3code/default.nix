{ den, ... }:
{
  flake-file.inputs.llm-agents = {
    url = "github:numtide/llm-agents.nix";
    # Keep llm-agents' own nixpkgs pin (which numtide's cache was built from).
    # Otherwise, T3 Code has to be compiled.
    inputs.nixpkgs.autoFollow = false;
  };

  den.aspects.apps.ai.t3code = {
    description = ''
      T3 Code, a desktop app for coding agents, from llm-agents. It uses the
      agents that are already installed. Its settings are linked in place, and
      auto-updates and telemetry are turned off. It brings the fonts its
      settings name. Its frontend is swapped for t3code-web, which has editable
      diffs, when that's for the same version.
    '';

    includes = with den.aspects; [
      # Fonts are named in ./client-settings.json
      fonts.cultivar
      fonts.unifora
    ];

    homeManager =
      {
        config,
        inputs',
        lib,
        pkgs,
        self',
        ...
      }:
      let
        # llm-agents puts its own copies of the agents first on T3 Code's
        # `PATH`. Leave them out, so it finds the ones Home Manager set up.
        stock = inputs'.llm-agents.packages.t3code.override { providerPackages = [ ]; };
        frontend = self'.packages.t3code-web;
        # The frontend only works with the version it was made from. When T3 Code
        # is newer, use its own until there's a new release (see docs/t3code.md).
        t3code =
          if lib.versions.pad 3 frontend.version == stock.version then
            pkgs.callPackage ./_with-frontend.nix {
              inherit frontend;
              t3code = stock;
            }
          else
            lib.warn "t3code-web ${frontend.version} isn't for T3 Code ${stock.version}, so it's left out" stock;
      in
      {
        # The default output only has the `t3` command, not the app
        home.packages = [ t3code.desktop ];

        home.sessionVariables = {
          T3CODE_DISABLE_AUTO_UPDATE = "true";
          # See https://github.com/pingdotgg/t3code/blob/main/docs/user/telemetry.md
          T3CODE_TELEMETRY_ENABLED = "false";
        };

        home.file.".t3/userdata/settings.json" = config.lib.file.mkSymlink ./settings.json;
        # The desktop app's own settings, such as its fonts
        home.file.".t3/userdata/client-settings.json" = config.lib.file.mkSymlink ./client-settings.json;
      };
  };
}
