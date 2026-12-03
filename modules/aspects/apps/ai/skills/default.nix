{
  aspectPath,
  lib,
  ...
}:
let
  description = ''
    Agent skills, shared by every agent: each skill in the packs given with the
    `agent-skills` quirk key is linked into ~/.agents/skills. Fails if two
    skills have the same name.
  '';

  normalize =
    v:
    {
      namespace = null;
      exclude = [ ];
    }
    // (if builtins.isAttrs v then v else { path = v; });

  skillsIn =
    pack:
    let
      dirs = builtins.attrNames (
        lib.filterAttrs (_: type: type == "directory") (builtins.readDir pack.path)
      );

      unknown = lib.subtractLists dirs pack.exclude;

      finalName = dir: if pack.namespace == null then dir else "${pack.namespace}-${dir}";
    in
    if unknown != [ ] then
      throw "agent-skills: ${toString pack.path} has no skill named ${lib.concatStringsSep ", " unknown}"
    else
      map (dir: {
        name = finalName dir;
        src = "${pack.path}/${dir}";
      }) (lib.subtractLists pack.exclude dirs);
in
{
  den.quirks.agent-skills.description = ''
    Skill packs to expose to every agent. A pack is a directory of skill
    directories. Give it as a path, or as an attrset:

      agent-skills = {
        path = "''${inputs.foo}/skills";
        namespace = "foo";           # optional: prefixes each link name
        exclude = [ "internal" ];    # optional: omit these skills entirely
      };

    NOTE: Skills must have unique names across all packs.
  '';

  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager =
      { agent-skills, ... }:
      let
        skills = lib.concatMap (pack: skillsIn (normalize pack)) agent-skills;

        duplicates = lib.filterAttrs (_: group: builtins.length group > 1) (
          lib.groupBy (skill: skill.name) skills
        );
      in
      if duplicates != { } then
        throw "agent-skills: duplicate skill names: ${lib.concatStringsSep ", " (builtins.attrNames duplicates)}"
      else
        {
          home.file = lib.listToAttrs (
            map (skill: lib.nameValuePair ".agents/skills/${skill.name}" { source = skill.src; }) skills
          );
        };
  };
}
