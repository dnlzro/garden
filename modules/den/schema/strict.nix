{ den, ... }:
{
  # Den refuses an undeclared attribute on a strict entity, instead of storing
  # it. Declare new attributes as options on `den.schema.<kind>` (e.g., see
  # ./user.nix).
  #
  # NOTE: This is `inputs.den.flakeModules.strict` without `aspect`. A strict
  # aspect refuses nested aspects, like `den.aspects.apps.git`, and the
  # aspect layout here, with names that follow file paths (see
  # /docs/aspect-names.md), is full of them.
  den.schema.host = den.lib.strict;
  den.schema.user = den.lib.strict;
  den.schema.home = den.lib.strict;
  den.schema.flake = den.lib.strict;
}
