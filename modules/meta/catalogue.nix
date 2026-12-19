# The aspect catalogue: every aspect, with what it's for and the fields of any
# metadata it reads from other aspects, a page per Host showing which aspects it
# and each of its Users get, and a page of every setting. They're generated from
# the aspects' descriptions and the metadata's and settings' declarations, and
# written by `write-files` (the files generator), so `nix flake check` fails if
# they're out of date.
#
# The `aspect-descriptions` check fails if an aspect has no description.
# Hosts' and Users' aspects don't need one, and aren't in the catalogue.
#
# Only aspects and settings that this flake's own files define are listed,
# with the descriptions written there, so nothing from Pleasance (like a
# Private aspect's name) ends up in a generated file.
{
  config,
  den,
  garden,
  inputs,
  lib,
  options,
  ...
}:
let
  inherit (den.lib.aspects.fx.keyClassification) isStructuralKey;

  root = "${inputs.self.outPath}/";
  isPublic = file: lib.hasPrefix root file;

  # Hosts' and Users' aspects, which aren't catalogued
  entityNames = map (host: host.name) garden.hosts ++ map (user: user.name) garden.users;

  # Whether a key inside an aspect is a Nested aspect, as in the settings
  # walker (../den/schema/_settings-type.nix): not one of Den's structural
  # keys, a Class, or an Attribute. A reserved key (`den.reservedKeys`) holds
  # metadata inside most aspects, but can also name an aspect, like
  # `macos.dock-apps`, so it counts if its value looks like one.
  isNested =
    k: v:
    (builtins.isAttrs v || builtins.isFunction v)
    && !(config.den.classes ? ${k})
    && !(config.den.attributes ? ${k})
    && (
      if lib.elem k config.den.reservedKeys then
        builtins.isAttrs v && (v ? description || v ? includes || v ? __functor)
      else
        !isStructuralKey k
    );

  # What a definition sets, as written: the values inside its `mkMerge`s,
  # `mkIf`s (whose condition holds), `mkOverride`s, and `mkOrder`s
  contentsOf =
    value:
    if value._type or null == "merge" then
      lib.concatMap contentsOf value.contents
    else if value._type or null == "if" then
      lib.optionals value.condition (contentsOf value.content)
    else if
      lib.elem (value._type or null) [
        "override"
        "order"
      ]
    then
      contentsOf value.content
    else
      [ value ];

  # Every aspect in one definition, as `{ path; description; }`, read from the
  # definition as written. `path` is the aspect's name, as a list.
  aspectsIn = path: value: lib.concatMap (aspectsIn' path) (contentsOf value);
  aspectsIn' =
    path: value:
    if builtins.isAttrs value then
      # A folder of Nested aspects, with nothing of its own, isn't one
      lib.optional (path != [ ] && !lib.all (k: isNested k value.${k}) (lib.attrNames value)) {
        inherit path;
        description = value.description or null;
      }
      ++ lib.concatLists (
        lib.mapAttrsToList (
          k: child:
          lib.optionals (if path == [ ] then !lib.elem k entityNames else isNested k child) (
            aspectsIn (path ++ [ k ]) child
          )
        ) value
      )
    else
      # A parametric aspect, which can't be read without its context
      lib.optional (path != [ ]) {
        inherit path;
        description = null;
      };

  # Each public definition's aspects, with the file it's in
  definitions =
    lib.concatMap (
      def:
      map (aspect: aspect // { file = lib.removePrefix root def.file; }) (
        aspectsIn [ ] (def.value.aspects or { })
      )
    ) (lib.filter (def: isPublic def.file) options.den.definitionsWithLocations)
    # Each namespace's aspects, like `seeds.checkouts`
    ++ lib.concatMap (
      namespace:
      lib.concatMap (
        def:
        map (
          aspect:
          aspect
          // {
            path = [ namespace ] ++ aspect.path;
            file = lib.removePrefix root def.file;
          }
        ) (aspectsIn [ ] def.value)
      ) (lib.filter (def: isPublic def.file) (options.${namespace}.definitionsWithLocations or [ ]))
    ) (lib.attrNames config.den.ful);

  # Every aspect, by name. An aspect can be defined in more than one file (a
  # Nested aspect in its parent's, too): its file is the one closest to its
  # name, and its description the first one written.
  aspects = lib.mapAttrs (
    name: defs:
    let
      byDepth = lib.sort (
        a: b: lib.length (lib.splitString "/" a.file) > lib.length (lib.splitString "/" b.file)
      ) defs;
      described = lib.filter (def: def.description != null) defs;
    in
    {
      inherit name;
      inherit (lib.head byDepth) file path;
      description = if described == [ ] then null else (lib.head described).description;
    }
  ) (lib.groupBy (def: lib.concatStringsSep "." def.path) definitions);

  undescribed = lib.attrNames (lib.filterAttrs (_: aspect: aspect.description == null) aspects);

  # The first paragraph of a description, on one line, to fit in a table
  summary =
    aspect:
    lib.replaceStrings [ "|" ] [ "\\|" ] (
      lib.concatStringsSep " " (
        map lib.trim (
          lib.splitString "\n" (lib.head (lib.splitString "\n\n" (lib.trim aspect.description)))
        )
      )
    );

  header = ''
    <!-- DO-NOT-EDIT. This file was generated from Nix (see modules/meta/catalogue.nix). -->
    <!-- Use `nix run .#write-files` to regenerate it. -->
  '';

  # From docs/catalogue/
  link = aspect: "[`${aspect.name}`](../../${aspect.file})";

  row = aspect: "| ${link aspect} | ${summary aspect} |";

  # The metadata keys that this flake's own files declare (see
  # ./garden/aspect-metadata.nix), as `{ key; selector; option; }`
  metadata = lib.sort (a: b: a.key < b.key) (
    lib.concatMap (
      def:
      lib.concatMap (lib.mapAttrsToList (
        key: declared:
        lib.throwIfNot (aspects ? ${declared.selector})
          "garden.aspectMetadata.${key}: its selector, `${declared.selector}`, isn't a catalogued aspect"
          {
            inherit key;
            inherit (declared) selector option;
          }
      )) (contentsOf def.value)
    ) (lib.filter (def: isPublic def.file) options.garden.aspectMetadata.definitionsWithLocations)
  );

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

  descriptionOf =
    option: lib.trim (option.description.text or option.description or "No description yet.");

  # Text on one line, to fit in a table
  oneLine =
    text:
    lib.replaceStrings [ "|" ] [ "\\|" ] (
      lib.concatStringsSep " " (lib.filter (line: line != "") (map lib.trim (lib.splitString "\n" text)))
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

  catalogue = ''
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
    )}'';

  hosts = lib.sort (a: b: a.name < b.name) garden.hosts;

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

  hostPage =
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
      }. To see why it gets one, follow the route in the [README](../../README.md#how-a-hosts-aspects-are-chosen). The descriptions are in the [catalogue](README.md).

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
    '';

  # The settings page: every setting that this flake's own files declare.
  # They're found the way the settings walker (../den/schema/_settings-type.nix)
  # finds them, but in each public definition as written, so Pleasance's are
  # left out. That walker reads only `den.aspects`, so the Seeds (which take
  # Home Manager options instead) have none.

  # Keys that the settings walker skips: Den's structural keys, and, below the
  # top level, Class names and Attributes
  skipKey =
    isRoot: k:
    isStructuralKey k || (!isRoot && (config.den.classes ? ${k} || config.den.attributes ? ${k}));

  # Every setting in one definition, as `{ aspect; path; option; }`. `aspect`
  # is the declaring aspect's name, and `path` the setting's, as lists.
  settingsIn =
    path: value:
    lib.concatMap (
      value:
      lib.optionals (builtins.isAttrs value) (
        lib.optionals (path != [ ]) (optionsIn path [ ] (ownSettings (value.settings or { })))
        ++ lib.concatLists (
          lib.mapAttrsToList (
            k: child: lib.optionals (!skipKey (path == [ ]) k) (settingsIn (path ++ [ k ]) child)
          ) value
        )
      )
    ) (contentsOf value);

  # An aspect's `settings` can be a module, like `{ options = …; }`
  ownSettings =
    raw: if raw ? options || raw ? config || raw ? imports then raw.options or { } else raw;

  optionsIn =
    aspect: path: value:
    if value._type or null == "option" then
      [
        {
          inherit aspect;
          path = aspect ++ path;
          option = value;
        }
      ]
    else if builtins.isAttrs value then
      lib.concatLists (lib.mapAttrsToList (k: optionsIn aspect (path ++ [ k ])) value)
    else
      [ ];

  settings = lib.sort (a: b: a.name < b.name) (
    lib.concatMap (
      def:
      map (
        setting:
        setting
        // {
          name = lib.concatStringsSep "." setting.path;
          aspectName = lib.concatStringsSep "." setting.aspect;
          file = lib.removePrefix root def.file;
          text = builtins.readFile def.file;
        }
      ) (settingsIn [ ] (def.value.aspects or { }))
    ) (lib.filter (def: isPublic def.file) options.den.definitionsWithLocations)
  );

  # Hosts and Users share one settings type, so whether a setting is a Host's
  # or a User's isn't in it. It's in the aspect: which of
  # `host.settings.<aspect>` and `user.settings.<aspect>` its file reads.
  setOn =
    setting:
    let
      reads =
        entity:
        lib.any (end: lib.hasInfix "${entity}.settings.${setting.aspectName}${end}" setting.text) [
          "."
          ")"
          ";"
          " "
          "\n"
        ];
    in
    if reads "host" && reads "user" then
      "Host and User"
    else if reads "host" then
      "Host"
    else if reads "user" then
      "User"
    else
      "Host or User";

  # An option's default or example, as Markdown
  render =
    value:
    if value._type or null == "literalMD" then
      value.text
    else if value._type or null == "literalExpression" then
      "`${value.text}`"
    else
      "`${lib.generators.toPretty { multiline = false; } value}`";

  defaultOf =
    option:
    if option ? defaultText then
      render option.defaultText
    else if option ? default then
      render option.default
    else
      "none, required";

  # GitHub's anchor for a setting's heading
  anchor = setting: lib.toLower (lib.replaceStrings [ "." ] [ "" ] setting.name);

  settingsPage = ''
    ${header}
    # Settings

    Every [setting](../../README.md#settings) that this flake's aspects declare. A Host setting goes under `den.hosts.<system>.<host>.settings`, and a User setting under `den.users.<user>.settings`, at the setting's path. Hosts and Users share one settings type, so whether a setting is a Host's or a User's comes from its aspect: whether it reads it from `host.settings` or `user.settings`.

    This page is generated from the settings' declarations (see [`modules/meta/catalogue.nix`](../../modules/meta/catalogue.nix)), so edit those, not this. The [aspect catalogue](README.md) lists the aspects themselves.

    | Setting | Set on | Default |
    | ------- | ------ | ------- |
    ${lib.concatMapStringsSep "\n" (
      setting:
      "| [`${setting.name}`](#${anchor setting}) | ${setOn setting} | ${
        lib.replaceStrings [ "|" ] [ "\\|" ] (defaultOf setting.option)
      } |"
    ) settings}
    ${lib.concatMapStrings (setting: ''

      ## `${setting.name}`

      A ${setOn setting} setting, from [`${setting.aspectName}`](../../${setting.file}).

      - Type: `${setting.option.type.description}`
      - Default: ${defaultOf setting.option}
      ${lib.optionalString (setting.option ? example) "- Example: ${render setting.option.example}\n"}
      ${lib.trim (setting.option.description.text or setting.option.description or "No description yet.")}
    '') settings}'';
in
{
  perSystem =
    { pkgs, ... }:
    lib.optionalAttrs (inputs ? files) {
      files.file = {
        "docs/catalogue/README.md".text = catalogue;
        "docs/catalogue/settings.md".text = settingsPage;
      }
      // lib.listToAttrs (
        map (host: lib.nameValuePair "docs/catalogue/${host.name}.md" { text = hostPage host; }) hosts
      );
    }
    // {
      checks.aspect-descriptions =
        lib.throwIf (undescribed != [ ])
          "These aspects have no description (give each one a `description`, saying what it's for):\n${lib.concatLines undescribed}"
          (pkgs.writeText "aspect-descriptions" "");
    };
}
