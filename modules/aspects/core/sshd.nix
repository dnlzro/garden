# Enable key-only root SSH access, for every user's SSH key (see
# secrets.ssh-keys)
{
  aspectPath,
  garden,
  lib,
  ...
}:
let
  # Every user's public SSH key
  userKeys = lib.pipe garden.users [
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
