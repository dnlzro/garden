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
      settings name.
    '';

    includes = with den.aspects; [
      # Fonts are named in ./client-settings.json
      fonts.cultivar
      fonts.unifora
    ];

    homeManager =
      { config, inputs', ... }:
      let
        # llm-agents puts its own copies of the agents first on T3 Code's
        # `PATH`. Leave them out, so it finds the ones Home Manager set up.
        t3code = inputs'.llm-agents.packages.t3code.override { providerPackages = [ ]; };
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
