{ lib, ... }:
{
  den.schema.user.imports = [
    {
      options.uid = lib.mkOption {
        type = lib.types.nullOr lib.types.int;
        default = null;
        description = ''
          This user's UID on this host. `null` lets NixOS allocate one.
          nix-darwin can't, so darwin hosts need it set (see
          `core.define-user`).
        '';
      };

      options.identity = lib.mkOption {
        type = lib.types.submodule {
          options = {
            name = lib.mkOption { type = lib.types.str; };
            email = lib.mkOption { type = lib.types.str; };
          };
        };
        description = ''
          Who this user is to version-control tools. Required for users who
          include `apps.git` or `apps.jj`.
        '';
      };
    }
  ];
}
