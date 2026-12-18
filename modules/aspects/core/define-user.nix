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

  # On NixOS, the `isNormalUser = true` from Den's define-user battery implies
  # `createHome = true`. nix-darwin has no `isNormalUser`: it only creates
  # users listed in `users.knownUsers`, defaults them to `createHome = false`
  # and `isHidden = true`, and can't allocate UIDs.
  darwinParity = { host, user, ... }: {
    name = "core/define-user/darwin-parity/${user.userName}@${host.name}";
    darwin =
      { config, ... }:
      {
        # Checks the final value, so a UID set on `users.users.<name>.uid`
        # instead of `den.hosts.<system>.<host>.users.<user>.uid` also passes.
        #
        # NOTE: nix-darwin's `uid` has no default, so reading it while it's
        # unset throws "used but not defined"; `tryEval` turns that into
        # `false`, so this message shows instead.
        assertions = [
          {
            assertion = (builtins.tryEval config.users.users.${user.userName}.uid).success;
            message = ''
              define-user: user ${user.userName} on darwin host ${host.name} has no UID.
              nix-darwin can't automatically allocate one; you must set:

                den.hosts.${host.system}.${host.name}.users.${user.userName}.uid

              (Tip: Run `id -u <user>` on the host to find an existing user's UID.)
            '';
          }
        ];

        users.knownUsers = [ user.userName ];
        users.users.${user.userName} = {
          createHome = lib.mkDefault true;
          # Hidden users don't appear on the Lock Screen or in System Settings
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
