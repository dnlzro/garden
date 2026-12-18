# Reads metadata an app aspect carries under a reserved key (see
# `den.reservedKeys`), such as `file-types`, for a selector aspect like
# `macos.file-handlers`. Den passes reserved keys through untyped, so the
# selector declares the key as an option, and this checks the aspect's value
# against it. A typo or a wrong value fails like any other option, naming the
# aspect, e.g.:
#
#   The option `den.aspects.apps.foo.file-types.extensons' does not exist.
#
# The value is a function, called with `args`, so it can refer to packages.
{ garden, lib, ... }:
{
  garden.lib.readAspectMetadata =
    {
      selector,
      key,
      option,
    }:
    aspect: args:
    let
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
}
