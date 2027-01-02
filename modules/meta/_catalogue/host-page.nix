# A Host's page: the aspects it and each of its Users get
{
  definitions,
  lib,
  markdown,
}:
let
  inherit (definitions) aspects;
  inherit (markdown) header link summary;

  # The catalogued aspects in an entity's resolved aspects, by name
  selected =
    entity:
    lib.unique (
      lib.filter (name: aspects ? ${name}) (
        map (node: lib.replaceStrings [ "/" ] [ "." ] node.identity) (
          lib.filter (node: node.isNamed) entity.hasAspect.allAspects
        )
      )
    );
in
host:
let
  users = lib.sort (a: b: a.name < b.name) (lib.attrValues host.users);
  byUser = lib.listToAttrs (map (user: lib.nameValuePair user.name (selected user)) users);
  mark = user: aspect: if lib.elem aspect.name byUser.${user.name} then "✓" else "";
in
''
  ${header}
  # `${host.name}`

  ${
    {
      nixos = "NixOS";
      darwin = "nix-darwin";
    }
    .${host.class} or host.class
  } on `${host.system}`, ${
    if users == [ ] then
      "with no Users."
    else
      "with ${lib.concatMapStringsSep ", " (user: "`${user.name}`") users} as its User${
        lib.optionalString (lib.length users > 1) "s"
      }."
  } Its aspect is in [`modules/hosts/${host.name}`](../../modules/hosts/${host.name}/default.nix).

  These are the aspects ${host.name} gets, from its own aspect, its Roles, ${
    if users == [ ] then
      "and the Default aspect"
    else
      "the Default aspect, and its Users, with a mark for each one a User gets"
  }. To see why it gets one, follow the route in the [README](../../README.md#how-a-host-is-composed). The descriptions are in the [catalogue](README.md).

  | Aspect ${lib.concatMapStrings (user: "| `${user.name}` ") users}| What it's for |
  | ------ ${lib.concatMapStrings (_: "| :-: ") users}| ------------- |
  ${lib.concatMapStringsSep "\n" (
    name:
    let
      aspect = aspects.${name};
    in
    "| ${link aspect} ${
      lib.concatMapStrings (user: "| ${mark user aspect} ") users
    }| ${summary aspect} |"
  ) (lib.sort (a: b: a < b) (selected host))}
''
