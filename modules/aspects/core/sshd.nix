{
  aspectPath,
  garden,
  lib,
  ...
}:
let
  description = ''
    Key-only SSH on NixOS hosts, with root login for every user's SSH key (see
    secrets.ssh-keys).
  '';

  # Every user's public SSH key
  userKeys = lib.pipe garden.users [
    (map (user: user.keys.ssh.pub))
    lib.unique
    (lib.filter builtins.pathExists)
  ];
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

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
