{
  aspectPath,
  lib,
  inputs,
  ...
}:
{
  flake-file.inputs.mattpocock-skills = {
    url = "github:mattpocock/skills";
    flake = false;
  };

  den.aspects = lib.setAttrByPath aspectPath {
    homeManager = {
      # TODO: Add quirk to easily configure skills for multiple agents. Maybe
      # don't configure this within OpenCode, but instead symlink to `~/.agents`
      # so all agents can access it.
      programs.opencode.skills = "${inputs.mattpocock-skills}/skills/productivity";
    };
  };
}
