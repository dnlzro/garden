{
  aspectPath,
  config,
  lib,
  rootPath,
  ...
}:
let
  description = ''
    SSH keys for hosts and users, generated and deployed with agenix. Builds
    on secrets.agenix.

    Each host and user gets an ed25519 key, stored alongside its age identity:

    - Hosts: `modules/hosts/<host>/ssh-host-key.{age,pub}`
    - Users: `modules/users/<user>/ssh-key.{age,pub}`

    The `.age` file is the private key, encrypted to the master keys and
    rekeyed for each host that uses it. The `.pub` file is the public key, in
    plain text.

    ## Host keys

    agenix decrypts the key to `/etc/ssh/ssh_host_ed25519_key` on activation,
    using the host's age identity. This allows a host to keep the same SSH
    fingerprint across reinstalls.

    Every host trusts every other host's key (via `programs.ssh.knownHosts`),
    as `<hostName>` and `<hostName>.local`.

    ## User keys

    agenix decrypts the key to `~/.ssh/id_ed25519` on activation, using the
    user's age identity. This means each user has the same SSH key on every
    host.

    ## Why not use the SSH keys as age identities?

    A common setup is `age.identityPaths = [ "/etc/ssh/ssh_host_ed25519_key" ]`.
    It isn't used here because ed25519 isn't post-quantum.

    ## Usage

      den.schema.host.includes = [ den.aspects.secrets.ssh-keys.hosts ];
      den.schema.user.includes = [ den.aspects.secrets.ssh-keys.users ];

    Then, from the devshell, run `agenix generate` followed by `agenix rekey`.
  '';

  keys = import ../../_lib/keys.nix { inherit rootPath; };

  hostKeyPath = "/etc/ssh/ssh_host_ed25519_key";

  # Every host with a generated key
  hostsWithKeys = lib.filter (host: builtins.pathExists (keys.hostKeys host.name).ssh.pub) (
    lib.concatMap lib.attrValues (lib.attrValues config.den.hosts)
  );

  knownHosts = lib.listToAttrs (
    map (
      host:
      lib.nameValuePair host.name {
        hostNames = [
          host.hostName
          "${host.hostName}.local"
        ];
        publicKeyFile = (keys.hostKeys host.name).ssh.pub;
      }
    ) hostsWithKeys
  );

  hostAspect = { host, ... }: {
    name = "ssh-keys/${host.name}";
    ${host.class}.config = lib.mkMerge [
      {
        age.secrets.ssh-host-key = {
          rekeyFile = (keys.hostKeys host.name).ssh.secret;
          # Defined by secrets.agenix
          generator.script = "ssh-key";
          settings.comment = "root@${host.hostName}";
          path = hostKeyPath;
          # Copy rather than link into /run/agenix, so sshd still finds a key
          # if agenix hasn't run yet
          symlink = false;
        };

        programs.ssh = { inherit knownHosts; };
      }
      # Only serve the managed key (otherwise, NixOS also generates an RSA one)
      (lib.optionalAttrs (host.class == "nixos") {
        services.openssh.hostKeys = [
          {
            path = hostKeyPath;
            type = "ed25519";
          }
        ];
      })
    ];
  };

  userAspect = { host, user, ... }: {
    name = "ssh-keys/${user.userName}@${host.name}";
    homeManager = { config, ... }: {
      age.secrets.ssh-key = {
        rekeyFile = (keys.userKeys user.name).ssh.secret;
        generator.script = "ssh-key";
        # NOTE: The same key is used on every host, so the comment doesn't
        # include a hostname
        settings.comment = user.userName;
        path = "${config.home.homeDirectory}/.ssh/id_ed25519";
      };
    };
  };
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    hosts = {
      inherit description;
      includes = [ hostAspect ];
    };

    users = {
      inherit description;
      includes = [ userAspect ];
    };
  };
}
