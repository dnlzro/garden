# Give aspects typed settings that hosts and users set, following Den's aspect
# settings pattern (see https://den.denful.dev/guides/aspect-settings/). An
# aspect declares options under `settings`, and they're set at the same path
# on the host or user:
#
#   den.aspects.<path>.settings.<name> = lib.mkOption { ... };
#   den.hosts.<system>.<host>.settings.<path>.<name> = ...;
#
# Aspects read them from `host.settings.<path>` (or `user.settings.<path>`).
{ den, lib, ... }:
let
  settingsOption = entityType: {
    options.settings = lib.mkOption {
      type = import ./_settings-type.nix { inherit den lib; };
      default = { };
      description = "Per-aspect typed settings (${entityType})";
    };
  };
in
{
  den.reservedKeys = [ "settings" ];

  den.schema.host.imports = [ (settingsOption "host") ];
  den.schema.user.imports = [ (settingsOption "user") ];
}
