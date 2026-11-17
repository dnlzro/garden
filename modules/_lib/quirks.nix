# Helpers for aspects that read a quirk from a list of other aspects (e.g.
# macos.dock-apps and macos.file-handlers). The leading underscore keeps
# import-tree from importing this file as a module.
{ lib }:
rec {
  # A producer for a quirk is either a plain value or a function of args.
  # If it's a function, call it with only the args it asks for.
  resolve = args: v: if lib.isFunction v then v (lib.intersectAttrs (lib.functionArgs v) args) else v;

  # Every arg a module could ask for. The module system only passes a module
  # the args it names, plus the always-present ones (config, lib, options, and
  # specialArgs); the rest (pkgs, inputs', ...) live in config._module.args.
  allModuleArgs = moduleArgs: moduleArgs.config._module.args // moduleArgs;

  # Resolve `quirk` on each aspect, in order, failing if one doesn't declare
  # it. `caller` names the calling aspect in errors. `moduleArgs` are the args
  # of the class module calling this.
  collect =
    caller: quirk: moduleArgs: aspects:
    map (
      a:
      resolve (allModuleArgs moduleArgs) (
        a.${quirk} or (throw "${caller}: ${a.name or "aspect"} does not declare ${quirk}")
      )
    ) aspects;

  # Name for an aspect applied to other aspects, e.g. "dock-apps(foo,bar)".
  name =
    caller: aspects: "${caller}(${lib.concatStringsSep "," (map (a: a.name or "<anon>") aspects)})";
}
