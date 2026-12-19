{
  den,
  inputs,
  ...
}:
{
  flake-file.inputs.mattpocock-skills = {
    url = "github:mattpocock/skills";
    flake = false;
  };

  den.aspects.apps.ai.skills.mattpocock = {
    description = ''
      Matt Pocock's engineering and productivity agent skills
      (`mattpocock/skills`).
    '';

    includes = [ den.aspects.apps.ai.skills ];
    agent-skills = [
      "${inputs.mattpocock-skills}/skills/engineering"
      "${inputs.mattpocock-skills}/skills/productivity"
    ];
  };
}
