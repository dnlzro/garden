# Allow declarative configuration of users as admins in nix-darwin
{ den, lib, ... }: {
  den.aspects.core.users.is-admin = {
    darwin =
      { config, ... }:
      let
        # Ignore users that don't have isAdmin set at all
        users = lib.filterAttrs (_: user: user.isAdmin != null) config.users.users;

        grantAdmin =
          name:
          let
            escapedName = lib.escapeShellArg name;
          in
          ''
            if id -u ${escapedName} >/dev/null 2>&1; then
              if ! dscl . -read /Groups/admin GroupMembership 2>/dev/null | grep -qw ${escapedName}; then
                echo "granting admin privileges to ${name}..." >&2
                dseditgroup -o edit -a ${escapedName} -t user admin
              fi
            else
              echo "warning: user '${name}' has isAdmin=true but does not exist, skipping..." >&2
            fi
          '';

        revokeAdmin =
          name:
          let
            escapedName = lib.escapeShellArg name;
          in
          ''
            if id -u ${escapedName} >/dev/null 2>&1; then
              if dscl . -read /Groups/admin GroupMembership 2>/dev/null | grep -qw ${escapedName}; then
                echo "revoking admin privileges from ${name}..." >&2
                dseditgroup -o edit -d ${escapedName} -t user admin
              fi
            fi
          '';

        setAdmin = name: user: if user.isAdmin then grantAdmin name else revokeAdmin name;
      in
      {
        options.users.users = lib.mkOption {
          type = lib.types.attrsOf (
            lib.types.submodule {
              options.isAdmin = lib.mkOption {
                type = lib.types.nullOr lib.types.bool;
                default = null;
                description = ''
                  Whether the user is a macOS admin (member of the `admin`
                  group).

                  `null` (the default) leaves the current membership untouched.
                  `true` grants admin privileges.
                  `false` revokes them.
                '';
              };
            }
          );
        };

        config.system.activationScripts.users.text = lib.mkIf (users != { }) (
          lib.mkAfter ''
            echo "managing admin group membership..." >&2
            ${lib.concatStringsSep "\n" (lib.mapAttrsToList setAdmin users)}
          ''
        );
      };
  };

  den.schema.host.includes = [ den.aspects.core.users.is-admin ];
}
