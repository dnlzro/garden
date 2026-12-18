{
  aspectPath,
  lib,
  ...
}:
let
  description = ''
    Install agent skills globally, from the packs that aspects produce under
    the `agent-skills` Den attribute.

    Each skill is linked into your `~/.agents/skills` directory and into
    Claude Code's skills directory.
  '';

  packType = lib.types.submodule {
    options = {
      path = lib.mkOption { type = lib.types.path; };
      namespace = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
      };
      exclude = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
      };
    };
  };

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
  den.attributes.agent-skills = {
    # A bare path is a pack with no namespace or exclusions
    type = lib.types.coercedTo lib.types.path (path: { inherit path; }) packType;
    description = ''
      Skill packs to expose to every agent. A pack is a directory of skill
      directories. Give it as a path, or as an attrset:

        agent-skills = {
          path = "''${inputs.foo}/skills";
          namespace = "foo";           # Optional: Prefixes each skill name
          exclude = [ "internal" ];    # Optional: Skills to leave out
        };

      Evaluation fails if `exclude` names a skill the pack doesn't have, or if
      two skills across all packs end up with the same name.
    '';
  };

  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager =
      { agent-skills, ... }:
      let
        skills = lib.concatMap skillsIn agent-skills;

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

          programs.claude-code.skills = lib.listToAttrs (
            map (skill: lib.nameValuePair skill.name skill.src) skills
          );
        };
  };
}
