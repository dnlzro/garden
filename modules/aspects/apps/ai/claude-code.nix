{
  den,
  ...
}:
{
  flake-file.inputs.llm-agents.url = "github:numtide/llm-agents.nix";

  den.aspects.apps.ai.claude-code = {
    description = ''
      Claude Code, Anthropic's coding agent, from llm-agents. Its global
      instructions are the `AGENTS.md` in this aspect's folder. It uses the MCP
      servers Home Manager knows about, and has its bundled skills, Claude.ai
      connectors, and commit attribution turned off. It brings Python, which
      Claude expects to have for editing files.
    '';

    includes = [ den.aspects.apps.python ];

    homeManager =
      { inputs', ... }:
      {
        programs.claude-code = {
          enable = true;
          package = inputs'.llm-agents.packages.claude-code;
          enableMcpIntegration = true;
          context = ./AGENTS.md;
          settings = {
            disableBundledSkills = true;
            syncClaudeAiSkills = false;
            # This skill ships in a built-in plugin, so `disableBundledSkills`
            # doesn't turn it off
            skillOverrides.plugin-authoring = "off";
            disableClaudeAiConnectors = true;
            disableArtifact = true;
            attribution = {
              commit = "";
              pr = "";
            };
          };
        };
      };
  };
}
