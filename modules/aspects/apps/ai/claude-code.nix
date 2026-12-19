{
  flake-file.inputs.llm-agents.url = "github:numtide/llm-agents.nix";

  den.aspects.apps.ai.claude-code = {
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
