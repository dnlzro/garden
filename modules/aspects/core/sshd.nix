{
  aspectPath,
  garden,
  lib,
  ...
}:
let
  userKeys = lib.pipe garden.users [
    (map (user: user.keys.ssh.pub))
    lib.unique
    (lib.filter builtins.pathExists)
  ];
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    # Reach it through Pangolin too, if the host runs Newt
    pangolin-resources = {
      name = "SSH";
      protocol = "tcp";
      port = 22;
    };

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
