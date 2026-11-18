# Enable key-only root SSH access, for every user's SSH key (see
# secrets.ssh-keys)
{
  aspectPath,
  config,
  lib,
  ...
}:
let
  # Every user's public SSH key, collected from every host
  userKeys = lib.pipe config.den.hosts [
    lib.attrValues
    (lib.concatMap lib.attrValues)
    (lib.concatMap (host: lib.attrValues host.users))
    (map (user: user.keys.ssh.pub))
    lib.unique
    (lib.filter builtins.pathExists)
  ];
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    nixos = {
      services.openssh = {
        enable = true;
        settings = {
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
          PermitRootLogin = "prohibit-password";
        };
      };

      users.users.root.openssh.authorizedKeys.keyFiles = userKeys;

      assertions = [
        {
          assertion = userKeys != [ ];
          message = "core.sshd: no user has an SSH key, so nobody could log in as root (run `agenix generate`)";
        }
      ];
    };
  };
}
