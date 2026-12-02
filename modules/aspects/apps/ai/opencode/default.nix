{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    OpenCode (v2, from llm-agents), with Claude models through Claude Code, the
    shared ../AGENTS.md, fish completions, and no background server.
  '';
in
{
  flake-file.inputs.llm-agents.url = "github:numtide/llm-agents.nix";

  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = [ den.aspects.integrations.gram-opencode ];

    homeManager =
      {
        config,
        inputs',
        pkgs,
        ...
      }:
      let
        llm = inputs'.llm-agents.packages;

        # llm-agents ships OpenCode v2 as `opencode2`, not `opencode` (as
        # upstream); re-expose to match
        opencode = pkgs.symlinkJoin {
          name = "opencode-${lib.getVersion llm.opencode2}";
          paths = [ llm.opencode2 ];
          meta = llm.opencode2.meta // {
            mainProgram = "opencode";
          };
          postBuild = "ln -s $out/bin/opencode2 $out/bin/opencode";
        };
      in
      {
        programs.opencode = {
          enable = true;
          package = opencode;
          # Provide Anthropic models via Claude Code
          extraPackages = lib.optional (inputs' ? llm-agents) llm.claude-code;
          enableMcpIntegration = true;
          settings = {
            model = "claude-agent/haiku";
            shell = lib.getExe pkgs.bash;
            update = "disable";
            permissions = [
              {
                action = "external_directory";
                resource = "/nix/store/**";
                effect = "allow";
              }
            ];
          };
        };

        # Don't run a background server.
        #
        # By default, the first app that starts OpenCode (e.g., a terminal in
        # Ghostty or Gram) spawns a server that outlives it, so macOS treats
        # that app as running in the background after it quits.
        #
        # With the service disabled, each client runs a private server that
        # quits along with it.
        xdg.configFile."opencode/service.json" = {
          text = builtins.toJSON { disabled = true; };
          force = true;
        };

        home.shellAliases.oc = "opencode";

        xdg.configFile."opencode/cli.json" = config.lib.file.mkSymlink ./cli.json;

        xdg.configFile."opencode/AGENTS.md" = config.lib.file.mkSymlink ../AGENTS.md;

        # Add Fish shell completions
        #
        # NOTE: `programs.fish.completions` only accepts text, not a derivation
        # source, so `xdg.configFile` with `runCommand` is the right approach
        # here
        #
        # NOTE: OpenCode crashes on startup if HOME is read-only, which it is in
        # the Nix sandbox (HOME=/homeless-shelter), so point it at $TMPDIR
        xdg.configFile."fish/completions/opencode.fish" = lib.mkIf config.programs.fish.enable {
          source = pkgs.runCommand "opencode.fish" { } ''
            export HOME=$TMPDIR
            ${lib.getExe opencode} --completions fish > $out
          '';
        };

        # Fish ships with built-in completions for Red Hat OpenShift (`oc`).
        # With `oc` aliased to opencode, that runs `opencode completion fish`,
        # which fails and dumps help text.
        #
        # Instead, shadow the built-in completions with a shim that reuses
        # opencode's completions.
        programs.fish.completions."oc" = ''
          complete -c oc --wraps opencode
        '';
      };
  };
}
