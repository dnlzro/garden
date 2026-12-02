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
