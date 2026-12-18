# Inputs the flake can do without, at least for a while (see
# /docs/inputs-chicken-or-the-egg.md)
{
  config,
  inputs,
  lib,
  ...
}:
let
  missing = lib.filterAttrs (_: input: !input.available) config.garden.optionalInputs;

  # "a", "a and b", or "a, b, and c"
  listing =
    items:
    if lib.length items < 3 then
      lib.concatStringsSep " and " items
    else
      lib.concatStringsSep ", " (lib.init items) + ", and " + lib.last items;
in
{
  options.garden.optionalInputs = lib.mkOption {
    description = ''
      Inputs that modules guard on (`inputs ? <name>`), so that the flake
      still evaluates without them, e.g., for `nix run .#write-flake` to add
      them to flake.nix. Every host warns about any that are missing.

      Guard only where the flake must evaluate without the input. Elsewhere,
      use `garden.lib.requireInput`, which fails if it's missing.
    '';
    default = { };
    type = lib.types.attrsOf (
      lib.types.submodule (
        { name, ... }:
        {
          options = {
            available = lib.mkOption {
              type = lib.types.bool;
              default = inputs ? ${name};
              defaultText = lib.literalExpression "inputs ? \${name}";
              description = "Whether the input is there to use.";
            };
            leavesOut = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              description = "What the flake leaves out without the input.";
            };
          };
        }
      )
    );
  };

  config = {
    garden.lib.requireInput =
      name: neededBy:
      inputs.${name} or (throw ''
        ${neededBy} needs the `${name}` input, but flake.nix doesn't have it. Add
        it with `nix run .#write-flake` (see /docs/inputs-chicken-or-the-egg.md).
      '');

    den.default.os.warnings = lib.mapAttrsToList (
      name: input:
      "The `${name}` input isn't available, so the flake leaves out ${listing input.leavesOut} (see /docs/inputs-chicken-or-the-egg.md)."
    ) missing;
  };
}
