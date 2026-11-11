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

  # Keys that are never child aspects, so the walker skips them:
  #
  # - Den's structural keys, which include reserved keys such as `settings`
  # - Registered class names (`nixos`, `homeManager`, ...)
  # - Registered quirk names
  #
  # Whatever remains under a node may be a child aspect.
  skipKey = k: isStructuralKey k || (den.classes or { }) ? ${k} || (den.quirks or { }) ? ${k};

  # A `settings` value is either:
  #
  # - A bare attrset of option declarations; e.g. `{ variant = mkOption ...; }`
  # - A module with `options`, `config`, and/or `imports`.
  #
  # The module form is detected by those top-level keys. Anything else is
  # wrapped as `options`.
  #
  # NOTE: a bare attrset that declares an option named `options`, `config` or
  # will `imports` be misread as the module form.
  reshape = raw: if raw ? options || raw ? config || raw ? imports then raw else { options = raw; };

  # hasSettingsDeep is true when this node has a `settings` block, or when some
  # non-skipped descendant does. The walker uses this to prune the tree, so only
  # branches that lead to settings get an option, and aspects without settings
  # add nothing.
  hasSettingsDeep =
    node:
    builtins.isAttrs node
    && (
      node ? settings
      || lib.any (k: !(skipKey k) && hasSettingsDeep (node.${k} or null)) (builtins.attrNames node)
    );

  # Builds the submodule for one aspect-tree node. A node can carry its *own*
  # settings, and also be the *parent* of aspects that do. So, the result
  # combines:
  #
  # - The node's own `options`, `config` and `imports`
  # - One nested submodule option per child that has settings somewhere below.
  nodeModule =
    node:
    let
      own = reshape (node.settings or { });
      children = lib.filterAttrs (k: v: !(skipKey k) && builtins.isAttrs v && hasSettingsDeep v) node;
    in
    {
      imports = own.imports or [ ];
      config = own.config or { };
      options =
        (own.options or { })
        // lib.mapAttrs (
          name: child:
          mkOption {
            type = types.submodule (nodeModule child);
            default = { };
            description = "Settings under ${name}";
          }
        ) children;
    };
in
types.submodule (nodeModule (den.aspects or { }))
