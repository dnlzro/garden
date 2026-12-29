{
  den,
  garden,
  lib,
  ...
}:
let
  description = ''
    SSH keys for hosts and users, generated and deployed with agenix.

    Each host and user gets an ed25519 key, stored alongside its age identity:

    - Hosts: `modules/hosts/<host>/ssh-host-key.{age,pub}`
    - Users: `modules/users/<user>/ssh-key.{age,pub}`

    The `.age` file is the private key, encrypted to the master keys and
    rekeyed for each host that uses it. The `.pub` file is the public key, in
    plain text.

    ## Host keys

    agenix decrypts the key to `/etc/ssh/ssh_host_ed25519_key` on activation,
    using the host's age identity, so a host keeps the same SSH fingerprint
    across reinstalls.

    Every host trusts every other host's key (via `programs.ssh.knownHosts`),
    as `<hostName>` and `<hostName>.local`. Hosts without any users only accept
    root (see core.sshd), so SSH logs into them as root by default.

    ## User keys

    agenix decrypts the key to `~/.ssh/id_ed25519` on activation, using the
    user's age identity, so each user has the same SSH key on every host.

    ## Why not use the SSH keys as age identities?

    A common setup is `age.identityPaths = [ "/etc/ssh/ssh_host_ed25519_key" ]`.
    It isn't used here because ed25519 isn't post-quantum.

    ## Usage

      den.schema.host.includes = [ den.aspects.secrets.ssh-keys.hosts ];
      den.schema.user.includes = [ den.aspects.secrets.ssh-keys.users ];

    Then, from the devshell, run `agenix generate` followed by `agenix rekey`.
  '';

  hostKeyPath = "/etc/ssh/ssh_host_ed25519_key";

  knownHosts =
    hostKeys:
    lib.listToAttrs (
      map (
        key:
        lib.nameValuePair key.name {
          hostNames = [
            key.hostName
            "${key.hostName}.local"
          ];
          inherit (key) publicKeyFile;
        }
      ) hostKeys
    );

  sshConfig =
    hostKeys:
    lib.concatMapStrings (key: ''
      Host ${key.hostName} ${key.hostName}.local
        User root
    '') (lib.filter (key: key.rootOnly) hostKeys);

  hostAspect =
    { host, ... }:
    {
      name = "ssh-keys/${host.name}";

      ssh-host-keys = garden.lib.ssh.hostKey host;

      # agenix decrypts it again at every boot
      ephemeral = hostKeyPath;

      includes = [ den.aspects.secrets.ssh-keys.fleet ];

      ${host.class} =
        { ssh-host-keys, ... }:
        let
          # Hosts without a key yet are left out
          hostKeys = garden.lib.ssh.generated (garden.lib.ssh.sortHostKeys ssh-host-keys);
        in
        {
          config = lib.mkMerge [
            {
              age.secrets.ssh-host-key = {
                rekeyFile = host.keys.ssh.secret;
                generator.script = "ssh-key";
                settings.comment = "root@${host.hostName}";
                path = hostKeyPath;
                # Decrypt straight to `hostKeyPath` instead of linking it into
                # `/run/agenix`, so sshd still finds a key if agenix hasn't run yet
                symlink = false;
              };

              programs.ssh = {
                knownHosts = knownHosts hostKeys;
                extraConfig = sshConfig hostKeys;
              };
            }
            # Only serve the managed key; otherwise, NixOS also generates RSA and
            # `mldsa44-ed25519` keys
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
    };

  userAspect =
    { host, user, ... }:
    let
      key = garden.lib.ssh.userKey user;
    in
    {
      name = "ssh-keys/${user.userName}@${host.name}";

      homeManager = { config, ... }: {
        age.secrets.ssh-key = {
          rekeyFile = user.keys.ssh.secret;
          generator.script = "ssh-key";
          # NOTE: The same user key is used on every host, so the comment doesn't
          # include a hostname
          settings.comment = user.userName;
          path = "${config.home.homeDirectory}/.ssh/id_ed25519";
        };
      };
    }
    # Users without a key yet are left out
    // lib.optionalAttrs (key != null) { ssh-user-keys = key; };
in
{
  den.aspects.secrets.ssh-keys = {
    inherit description;

    hosts = {
      description = ''
        The part of `secrets.ssh-keys` for each host. Every host gets it through
        `den.schema.host.includes`, so you don't include it yourself.
      '';
      includes = [ hostAspect ];
    };

    users = {
      description = ''
        The part of `secrets.ssh-keys` for each user. Every user gets it through
        `den.schema.user.includes`, so you don't include it yourself.
      '';
      includes = [ userAspect ];
    };
  };
}
