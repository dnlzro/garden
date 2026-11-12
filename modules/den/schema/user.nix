{ lib, ... }:
{
  den.schema.user.imports = [
    {
      options.uid = lib.mkOption {
        type = lib.types.nullOr lib.types.int;
        default = null;
        description = ''
          UID of this user account on this host. Required on nix-darwin, which
          has no UID auto-allocation (see the define-user battery).
        '';
      };
    }
  ];
}
