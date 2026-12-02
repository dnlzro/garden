# Per-aspect settings type generator; see
# https://den.denful.dev/guides/aspect-settings/
#
# Walks the `den.aspects` tree and mirrors every branch that declares a
# `settings` block into one typed submodule, so an aspect's settings are read
# and written at the same path as the aspect itself:
#
#   den.aspects.<path>.settings  ->  host.settings.<path>.*
#
# Required setup (outside this file):
#
# 1. Reserve the `settings` key, so Den passes it through untouched instead of
#    dispatching it as class content or as a nested aspect:
#
#      den.reservedKeys = [ "settings" ];
#
# 2. Attach the type to the host schema from any module that receives `den`:
#
#      den.schema.host.imports = [{
#        options.settings = lib.mkOption {
#          type = import ./_settings-type.nix { inherit den lib; };
#          default = { };
#          description = "Per-aspect typed settings";
#        };
#      }];
#
# The leading underscore keeps import-tree from auto-importing this file.
#
# NOTE: The same type can be attached to other entity kinds, such as
# `den.schema.user`, to get a mirrored namespace there.
{ den, lib }:
let
  inherit (lib) mkOption types;
  inherit (den.lib.aspects.fx.keyClassification) isStructuralKey;

  # Keys that the walker skips because they're never nested aspects:
  #
  # - Den's structural keys, which include reserved keys such as `settings`
  # - Below the root only: registered class names (`nixos`, `homeManager`, ...)
  #   and quirk keys, since inside an aspect those keys hold that class's module
  #   or that key's quirks
  #
  # The root is exempt from the class/quirk key rule, since the keys of
  # `den.aspects` are always aspect names. That way `den.quirks.my` can sit
  # beside `den.aspects.my.*`.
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

  # A `settings` value is either:
  #
  # - A bare attrset of option declarations; e.g. `{ variant = mkOption ...; }`
  # - A module with `options`, `config`, and/or `imports`.
  #
  # The module form is detected by those top-level keys. Anything else is
  # wrapped as `options`.
  #
  # NOTE: a bare attrset that declares an option named `options`, `config`, or
  # `imports` will be misread as the module form.
  reshape = raw: if raw ? options || raw ? config || raw ? imports then raw else { options = raw; };

  # hasSettingsDeep is true when this node has a `settings` block, or when some
  # non-skipped descendant does (or collides, see above). The walker uses this
  # to prune the tree, so only branches that lead to settings get an option,
  # and aspects without settings add nothing.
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

  # Builds the submodule for the aspect-tree node at `path`. A node can carry
  # its _own_ settings, and also be the _parent_ of aspects that do. So, the
  # result combines:
  #
  # - The node's own `options`, `config` and `imports`
  # - One nested submodule option per child that has settings somewhere below.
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
