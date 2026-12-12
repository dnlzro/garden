{
  aspectPath,
  den,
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
    includes = [ den.aspects.apps.ai.skills ];
    agent-skills = [
      "${inputs.mattpocock-skills}/skills/engineering"
      "${inputs.mattpocock-skills}/skills/productivity"
    ];
  };
}
