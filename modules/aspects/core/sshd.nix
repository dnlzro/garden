{
  aspectPath,
  den,
  garden,
  lib,
  ...
}:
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

    # Every user's key, from secrets.ssh-keys.users
    includes = [ den.aspects.secrets.ssh-keys.fleet ];

    nixos =
      { ssh-user-keys, ... }:
      let
        userKeys = garden.lib.ssh.sortUserKeys ssh-user-keys;
      in
      {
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
