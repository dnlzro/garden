{
  flake-file.inputs.llm-agents.url = "github:numtide/llm-agents.nix";

  den.aspects.apps.ai.antigravity-cli = {
    description = ''
      Antigravity CLI, Google's coding agent, from llm-agents. Run it as `agy`.
      Its global instructions are the `AGENTS.md` in this aspect's folder. It
      uses the MCP servers Home Manager knows about, and doesn't update itself.
    '';

    homeManager =
      { inputs', ... }:
      {
        programs.antigravity-cli = {
          enable = true;
          package = inputs'.llm-agents.packages.antigravity-cli;
          enableMcpIntegration = true;
          context.AGENTS = ./AGENTS.md;
        };
      };
  };
}
