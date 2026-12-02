{
  aspectPath,
  den,
  lib,
  inputs,
  ...
}:
let
  description = ''
    Matt Pocock's productivity agent skills (github:mattpocock/skills), installed
    through apps.ai.skills.
  '';
in
{
  flake-file.inputs.mattpocock-skills = {
    url = "github:mattpocock/skills";
    flake = false;
  };

  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = [ den.aspects.apps.ai.skills ];
    agent-skills = "${inputs.mattpocock-skills}/skills/productivity";
  };
}
