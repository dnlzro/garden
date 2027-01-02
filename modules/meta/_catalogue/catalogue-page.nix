# The catalogue page: every aspect, by group, with the metadata its group's
# aspects read
{
  definitions,
  hosts,
  lib,
  markdown,
}:
let
  inherit (definitions) aspects metadata;
  inherit (markdown)
    defaultOf
    descriptionOf
    header
    link
    oneLine
    render
    summary
    ;

  row = aspect: "| ${link aspect} | ${summary aspect} |";

  # An option's fields, if its type has any (like a submodule's), as
  # `{ path; option; }`, each followed by its own fields
  fieldsOf = path: option: fieldsIn path (option.type.getSubOptions [ ]);
  fieldsIn =
    path: options:
    lib.concatLists (
      lib.mapAttrsToList (
        name: value:
        let
          path' = path ++ [ name ];
        in
        # A "shallow" field is shown, but not its own fields
        if lib.isOption value then
          lib.optionals (value.visible or true != false && !(value.internal or false)) (
            [
              {
                path = path';
                option = value;
              }
            ]
            ++ lib.optionals (value.visible or true == true) (fieldsOf path' value)
          )
        else if builtins.isAttrs value then
          fieldsIn path' value
        else
          [ ]
      ) (removeAttrs options [ "_module" ])
    );

  fieldRow =
    field:
    "| `${lib.concatStringsSep "." field.path}` | `${field.option.type.description}` | ${oneLine (defaultOf field.option)} | ${oneLine (descriptionOf field.option)}${
      lib.optionalString (
        field.option ? example
      ) " For example, ${oneLine (render field.option.example)}."
    } |";

  metadataSection =
    declared:
    let
      fields = fieldsOf [ ] declared.option;
    in
    ''

      ### `${declared.key}`, for `${declared.selector}`

      Declared by the aspects you give ${link aspects.${declared.selector}}.

      ${descriptionOf declared.option}
      ${
        if lib.length fields == 0 then
          "\n- Type: `${declared.option.type.description}`\n"
        else
          ''

            | Field | Type | Default | What it's for |
            | ----- | ---- | ------- | ------------- |
            ${lib.concatMapStringsSep "\n" fieldRow fields}
          ''
      }'';

  groups = lib.groupBy (aspect: lib.head aspect.path) (lib.attrValues aspects);
in
''
  ${header}
  # Aspect catalogue

  Every aspect in this flake, apart from the Hosts' and Users' own, with the first paragraph of its description. The full description is in the aspect's file. For which aspects each Host and User gets, see its page:

  ${lib.concatMapStrings (host: "- [`${host.name}`](${host.name}.md)\n") hosts}
  For the settings that aspects take from each Host or User, see [Settings](settings.md).

  A few aspects read metadata from the aspects you give them, like the file types that an app can open. What each one reads, and its fields, are after its group's table.

  This page is generated from the aspects' descriptions and the metadata's declarations (see [`modules/meta/catalogue.nix`](../../modules/meta/catalogue.nix)), so edit those, not this.
  ${lib.concatStrings (
    lib.mapAttrsToList (group: members: ''

      ## `${group}`

      | Aspect | What it's for |
      | ------ | ------------- |
      ${lib.concatMapStringsSep "\n" row (lib.sort (a: b: a.name < b.name) members)}
      ${lib.concatMapStrings metadataSection (
        lib.filter (declared: lib.head (lib.splitString "." declared.selector) == group) metadata
      )}'') groups
  )}''
