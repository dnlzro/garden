{ den, ... }:
{
  # Close Den's entity kinds: an undeclared attribute is an error instead of
  # being silently stored. Declare new attributes as options on
  # `den.schema.<kind>` (see ./user.nix).
  #
  # This mirrors `inputs.den.flakeModules.strict`, minus `aspect`: strict
  # aspects refuse direct-child sub-aspects (`den.aspects.apps.git`), which the
  # file-based aspect layout in `outputs.nix` relies on.
  den.schema.host = den.lib.strict;
  den.schema.user = den.lib.strict;
  den.schema.home = den.lib.strict;
  den.schema.flake = den.lib.strict;
}
