# The settings type generator from Den's aspect settings guide:
# https://den.denful.dev/guides/aspect-settings/
{ den, lib }:
let
  inherit (lib) mkOption types;
  inherit (den.lib.aspects.fx.keyClassification) isStructuralKey;

  # The walker skips keys that are never nested aspects: Den's structural keys
  # (which include reserved keys like `settings`), and, below the root, class
  # names and quirk keys. Inside an aspect, Den reads those as that class's
  # module or that key's quirks. Every key of `den.aspects` is an aspect name,
  # so at the root, `den.aspects.my` can share a name with `den.quirks.my`.
  reserved = k: (den.classes or { }) ? ${k} || (den.quirks or { }) ? ${k};
  skipKey = isRoot: k: isStructuralKey k || (!isRoot && reserved k);

  # A below-root aspect named like a class or quirk key that declares real
  # options in `settings`. Den reads it as that class's module or that key's
  # quirks, so its settings would vanish, leaving only a "does not exist" error
  # where the value is set. The walker keeps these so `nodeModule` can throw a
  # clear error instead.
  hasOptions =
    v:
    builtins.isAttrs v && (v._type or null == "option" || lib.any hasOptions (builtins.attrValues v));
  collides =
    isRoot: k: v:
    !isRoot && reserved k && builtins.isAttrs v && hasOptions (v.settings or { });

  # A `settings` value is either a bare attrset of option declarations (e.g.,
  # `{ variant = mkOption ...; }`), or a module with `options`, `config`, or
  # `imports`.
  #
  # NOTE: A bare attrset that declares an option named `options`, `config`, or
  # `imports` is misread as a module.
  reshape = raw: if raw ? options || raw ? config || raw ? imports then raw else { options = raw; };

  hasSettingsDeep =
    isRoot: node:
    builtins.isAttrs node
    && (
      node ? settings
      || lib.any (
        k:
        let
          v = node.${k} or null;
        in
        (!(skipKey isRoot k) && hasSettingsDeep false v) || collides isRoot k v
      ) (builtins.attrNames node)
    );

  nodeModule =
    path: node:
    let
      isRoot = path == [ ];
      own = reshape (node.settings or { });
      children = lib.filterAttrs (
        k: v: (!(skipKey isRoot k) && builtins.isAttrs v && hasSettingsDeep false v) || collides isRoot k v
      ) node;
      kindOf = name: if (den.quirks or { }) ? ${name} then "quirk key" else "class";
    in
    {
      imports = own.imports or [ ];
      config = own.config or { };
      options =
        (own.options or { })
        // lib.mapAttrs (
          name: child:
          if collides isRoot name child then
            throw "den settings: aspect `${
              lib.concatStringsSep "." (path ++ [ name ])
            }` declares settings, but `${name}` is a registered ${kindOf name}, so den reads it as that data and its settings would be dropped. Rename the aspect or the ${kindOf name}."
          else
            mkOption {
              type = types.submodule (nodeModule (path ++ [ name ]) child);
              default = { };
              description = "Settings under ${name}";
            }
        ) children;
    };
in
types.submodule (nodeModule [ ] (den.aspects or { }))
