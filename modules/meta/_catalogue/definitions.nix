# Reads the aspects, and the metadata keys they can declare, from this flake's
# own files, as written
{
  config,
  den,
  garden,
  inputs,
  lib,
  options,
}:
let
  inherit (den.lib.aspects.fx.keyClassification) isStructuralKey;

  root = "${inputs.self.outPath}/";
  isPublic = file: lib.hasPrefix root file;

  # Hosts' and Users' aspects, which aren't catalogued
  entityNames = map (host: host.name) garden.hosts ++ map (user: user.name) garden.users;

  # Whether a key inside an aspect is a Nested aspect, as in the settings
  # walker (../../den/schema/_settings-type.nix): not one of Den's structural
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

  # Every aspect in one definition, as `{ path; description; settings; }`, read
  # from the definition as written. `path` is the aspect's name, as a list.
  aspectsIn = path: value: lib.concatMap (aspectsIn' path) (contentsOf value);
  aspectsIn' =
    path: value:
    if builtins.isAttrs value then
      # A folder of Nested aspects, with nothing of its own, isn't one
      lib.optional (path != [ ] && !lib.all (k: isNested k value.${k}) (lib.attrNames value)) {
        inherit path;
        description = value.description or null;
        settings = value.settings or { };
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
        settings = { };
      };

  # Each public definition's aspects, with the file it's in
  definitions = lib.concatMap (
    def:
    map (aspect: aspect // { file = lib.removePrefix root def.file; }) (
      aspectsIn [ ] (def.value.aspects or { })
    )
  ) (lib.filter (def: isPublic def.file) options.den.definitionsWithLocations);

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

  # The metadata keys that this flake's own files declare (see
  # ../garden/aspect-metadata.nix), as `{ key; selector; option; }`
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
in
{
  inherit
    aspects
    contentsOf
    definitions
    metadata
    root
    ;
}
