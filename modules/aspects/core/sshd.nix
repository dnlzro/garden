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
    description = ''
      Runs an SSH server on NixOS hosts, with password logins turned off. You
      log in as `root`, with the SSH key of any user in this flake. When the
      host runs Newt, you can also reach it through Pangolin.
    '';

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
