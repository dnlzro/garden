# Metadata that an app aspect carries under a reserved key (see
# `den.reservedKeys`), such as `file-types`, for a selector aspect like
# `macos.file-handlers` to read.
#
# A selector declares its key under `garden.aspectMetadata`, with the option
# that its value must match. That reserves the key, which stops Den from
# dispatching it as a Class or Nested aspect, and puts its fields in the aspect
# catalogue (see ../catalogue.nix).
#
# Den passes reserved keys through untyped, so `readAspectMetadata` checks an
# aspect's value against the option. A typo or a wrong value fails like any
# other option, naming the aspect, e.g.:
#
#   The option `den.aspects.apps.foo.file-types.extensons' does not exist.
#
# The value is a function, called with `args`, so it can refer to packages.
{
  config,
  garden,
  lib,
  ...
}:
{
  options.garden.aspectMetadata = lib.mkOption {
    type = lib.types.lazyAttrsOf (
      lib.types.submodule {
        options = {
          selector = lib.mkOption {
            type = lib.types.str;
            description = "The aspect that reads this key, e.g. `macos.file-handlers`.";
          };
          option = lib.mkOption {
            type = lib.types.raw;
            description = "The option that the key's value must match, from `lib.mkOption`.";
          };
        };
      }
    );
    default = { };
    description = "Metadata keys that app aspects can declare, by key.";
  };

  config = {
    den.reservedKeys = lib.attrNames config.garden.aspectMetadata;

    garden.lib.readAspectMetadata =
      key: aspect: args:
      let
        inherit (garden.aspectMetadata.${key}) selector option;
        name = garden.lib.nameOfAspect aspect;
        value = aspect.${key} or (throw "${selector}: ${name} does not declare `${key}`");
      in
      (lib.evalModules {
        prefix = [
          "den"
          "aspects"
        ]
        ++ lib.splitString "." name;
        modules = [
          { options.${key} = option; }
          {
            _file = "den.aspects.${name}";
            config.${key} = value args;
          }
        ];
      }).config.${key};
  };
}
