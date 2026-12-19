{
  den,
  lib,
  ...
}:
{
  flake-file.inputs.llm-agents.url = "github:numtide/llm-agents.nix";

  den.aspects.apps.ai.opencode = {
    description = ''
      OpenCode, a coding agent, from llm-agents. It runs Anthropic models
      through Claude Code, uses the MCP servers Home Manager knows about, and
      doesn't update itself. With Gram, it can read the editor's state (see
      `integrations.gram-opencode`).
    '';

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

        # llm-agents installs OpenCode v2 as `opencode2`, so link it as
        # `opencode`, the name upstream uses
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
          # The `claude-agent` provider (see `model`) runs Anthropic models
          # through Claude Code
          extraPackages = [ llm.claude-code ];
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

        # Turn off OpenCode's background service. Otherwise the first app that
        # starts OpenCode (e.g., Ghostty or Gram) spawns a server that outlives
        # it, so macOS shows that app as running in the background after it
        # quits. With the service off, each client runs its own server, which
        # quits with it.
        xdg.configFile."opencode/service.json" = {
          text = builtins.toJSON { disabled = true; };
          force = true;
        };

        home.shellAliases.oc = "opencode";

        xdg.configFile."opencode/cli.json" = config.lib.file.mkSymlink ./cli.json;

        xdg.configFile."opencode/AGENTS.md" = config.lib.file.mkSymlink ../AGENTS.md;

        # `programs.fish.completions` only takes text, not a file, so this
        # writes the generated completions with `xdg.configFile`
        #
        # NOTE: OpenCode crashes on startup when it can't create its log
        # directory under `$HOME`. In the Nix sandbox, `HOME` is
        # `/homeless-shelter`, which can't be created, so point it at `$TMPDIR`.
        xdg.configFile."fish/completions/opencode.fish" = lib.mkIf config.programs.fish.enable {
          source = pkgs.runCommand "opencode.fish" { } ''
            export HOME=$TMPDIR
            ${lib.getExe opencode} --completions fish > $out
          '';
        };

        # Fish ships completions for Red Hat OpenShift's `oc`, which run
        # `oc completion fish`. With `oc` aliased to `opencode`, that fails and
        # prints OpenCode's help. This file shadows them with OpenCode's own.
        programs.fish.completions."oc" = ''
          complete -c oc --wraps opencode
        '';
      };
  };
}
