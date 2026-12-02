{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    Den's define-user battery, plus parity on nix-darwin, where users would
    otherwise get no home directory and stay hidden. Each user on a darwin host
    needs an explicit `uid`.
  '';

  # Bring nix-darwin up to parity with NixOS for Den-defined users.
  #
  # On NixOS, `isNormalUser = true` (set by den's define-user battery)
  # implies `createHome = true`, which creates a full user account as expected.
  # nix-darwin has no `isNormalUser` equivalent, and instead defaults to:
  #
  # - `users.users.<name>.createHome = false`
  # - `users.users.<name>.isHidden = true`
  # - `users.knownUsers = [ ]`
  #
  # Therefore, a bare `den.hosts.<system>.<host>.users.<user> = { }` doesn't
  # really create a new user at all.
  #
  # NOTE: nix-darwin (unlike NixOS) has no UID auto-allocation, so the UID must
  # still be set *explicitly* per host, via
  # `den.hosts.<system>.<host>.users.<user>.uid`. Evaluation fails if it isn't.
  darwinParity = { host, user, ... }: {
    name = "core/define-user/darwin-parity/${user.userName}@${host.name}";
    darwin =
      { config, ... }:
      {
        # Check the _final_ value, so a UID set on `users.users.<name>.uid`
        # (instead of `den.hosts.<system>.<host>.users.<user>.uid`) also
        # satisfies it
        assertions = [
          {
            assertion = config.users.users.${user.userName}.uid != null;
            message = ''
              define-user: user ${user.userName} on darwin host ${host.name} has no UID.
              nix-darwin can't automatically allocate one; you must set:

                den.hosts.${host.system}.${host.name}.users.${user.userName}.uid

              (Tip: Run `id -u <user>` on the host to find an existing user's UID.)
            '';
          }
        ];

        # Enable declarative management of the user; otherwise, the user won't
        # be created at all
        users.knownUsers = [ user.userName ];
        users.users.${user.userName} = {
          # Create a home directory for the user (at `/Users/<userName>`)
          createHome = lib.mkDefault true;
          # Un-hide the user; otherwise, they won't appear on the Lock Screen
          # and in System Settings
          isHidden = lib.mkDefault false;
        }
        // lib.optionalAttrs (user.uid != null) {
          uid = lib.mkDefault user.uid;
        };
      };
  };
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = [
      den.batteries.define-user
      darwinParity
    ];
  };
}
