# The Roles page: each Role, the Hosts that include it, and the aspects it
# brings
{
  definitions,
  den,
  hosts,
  lib,
  markdown,
}:
let
  inherit (definitions) aspects;
  inherit (markdown) header link summary;

  nameOf = lib.concatStringsSep ".";

  # The names of an aspect's includes. `macos.defaults._` stands for every
  # aspect under `macos.defaults`, and resolves to one that includes them.
  includesOf =
    aspect:
    lib.concatMap (
      include:
      if include ? __aspectChain then [ (nameOf include.__aspectChain) ] else includesOf (include { })
    ) aspect.includes;

  includedBy = role: lib.filter (host: host.hasAspect den.aspects.roles.${role}) hosts;

  roleSection = role: ''

    ## `${role}`

    ${aspects."roles.${role}".description}
    Included by ${
      lib.concatMapStringsSep ", " (host: "[`${host.name}`](${host.name}.md)") (includedBy role)
    }.

    | Aspect | What it's for |
    | ------ | ------------- |
    ${lib.concatMapStringsSep "\n" (name: "| ${link aspects.${name}} | ${summary aspects.${name}} |") (
      lib.sort (a: b: a < b) (lib.filter (name: aspects ? ${name}) (includesOf den.aspects.roles.${role}))
    )}
  '';

  roles = map (aspect: lib.last aspect.path) (
    lib.filter (aspect: lib.head aspect.path == "roles") (lib.attrValues aspects)
  );
in
''
  ${header}
  # Roles

  What each [Role](../roles.md) is for, the Hosts that include it, and the aspects it brings.

  This page is generated from the Roles themselves (see [`modules/aspects/roles`](../../modules/aspects/roles)), so edit those, not this.
  ${lib.concatMapStrings roleSection roles}''
