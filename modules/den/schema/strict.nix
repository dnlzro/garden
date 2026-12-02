{ den, ... }:
{
  # Close Den's entity kinds so that an undeclared attribute is an error instead
  # of being silently stored. Declare new attributes as options on
  # `den.schema.<kind>` (e.g., see ./user.nix).
  #
  # NOTE: This mirrors the module inputs.den.flakeModules.strict, minus
  # `aspect`. We do this because strict aspects refuse direct-child nested
  # aspects (e.g., `den.aspects.apps.git`), which the file-based aspect layout
  # in outputs.nix relies on.
  den.schema.host = den.lib.strict;
  den.schema.user = den.lib.strict;
  den.schema.home = den.lib.strict;
  den.schema.flake = den.lib.strict;
}
