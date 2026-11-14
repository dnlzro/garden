# Helpers shared by batteries. The leading underscore keeps import-tree from
# importing this file as a module.
{
  lib,
  rootPath,
}:
rec {
  hostsDir = rootPath + "/modules/hosts";
  usersDir = rootPath + "/modules/users";

  # Where a host's generated keys live, by host name. Each key has a `secret`
  # (encrypted with agenix) and a `pub` (plain text, written by the generator).
  hostKeys =
    host:
    let
      dir = hostsDir + "/${host}";
    in
    {
      age = {
        secret = dir + "/age-identity.age";
        pub = dir + "/age-identity.pub";
      };
      ssh = {
        secret = dir + "/ssh-host-key.age";
        pub = dir + "/ssh-host-key.pub";
      };
    };

  # Where a user's generated keys live, by user name. Same layout as hostKeys.
  userKeys =
    user:
    let
      dir = usersDir + "/${user}";
    in
    {
      age = {
        secret = dir + "/age-identity.age";
        pub = dir + "/age-identity.pub";
      };
      ssh = {
        secret = dir + "/ssh-key.age";
        pub = dir + "/ssh-key.pub";
      };
    };

  # A producer for a quirk is either a plain value or a function of args.
  # If it's a function, call it with only the args it asks for.
  resolve = args: v: if lib.isFunction v then v (lib.intersectAttrs (lib.functionArgs v) args) else v;

  # Every arg a module could ask for. The module system only passes a module
  # the args it names, plus the always-present ones (config, lib, options, and
  # specialArgs); the rest (pkgs, inputs', ...) live in config._module.args.
  allModuleArgs = moduleArgs: moduleArgs.config._module.args // moduleArgs;

  # Resolve `quirk` on each aspect, in order, failing if one doesn't declare
  # it. `moduleArgs` are the args of the class module calling this.
  collectQuirk =
    battery: quirk: moduleArgs: aspects:
    map (
      a:
      resolve (allModuleArgs moduleArgs) (
        a.${quirk} or (throw "${battery}: ${a.name or "aspect"} does not declare ${quirk}")
      )
    ) aspects;

  # Name for a battery applied to aspects, e.g. "dock-apps(foo,bar)".
  name =
    battery: aspects: "${battery}(${lib.concatStringsSep "," (map (a: a.name or "<anon>") aspects)})";
}
