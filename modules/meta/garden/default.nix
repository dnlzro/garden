# Provide values and helpers (specific to this flake) to every module via the
# argument `garden`
{ config, lib, ... }:
let
  readOnly =
    type: description: default:
    lib.mkOption {
      inherit type description default;
      readOnly = true;
    };
in
{
  options.garden = {
    hosts = readOnly (lib.types.listOf lib.types.raw) "Every den host, as a flat list." (
      lib.concatMap lib.attrValues (lib.attrValues config.den.hosts)
    );

    users =
      readOnly (lib.types.listOf lib.types.raw)
        "Every den user (one entry per host they're on), as a flat list."
        (lib.concatMap (host: lib.attrValues host.users) config.garden.hosts);

    lib = lib.mkOption {
      type = lib.types.lazyAttrsOf lib.types.raw;
      default = { };
      description = "Helper functions specific to this flake, each defined in its own file.";
    };
  };

  config._module.args.garden = config.garden;
}
