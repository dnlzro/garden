{
  config,
  lib,
  rootPath,
  ...
}:
let
  description = ''
    SSH host keys generated and deployed with agenix. See also: the agenix-host
    battery, which this builds on.

    Each host gets an ed25519 host key, stored alongside its age identity:

    - `modules/hosts/<host>/ssh-host-key.age`: the private key, encrypted
      to the master keys, and rekeyed for the host.
    - `modules/hosts/<host>/ssh-host-key.pub`: the public key, in plain text.

    agenix decrypts the key to `/etc/ssh/ssh_host_ed25519_key` on activation,
    using the host's age identity. So, once that identity is installed, a host
    keeps the same SSH fingerprint across reinstalls.

    NOTE: The SSH key is _not_ an agenix identity (unlike the common
    `age.identityPaths = [ "/etc/ssh/ssh_host_ed25519_key" ]` setup). This is
    preferred because ed25519 isn't post-quantum.

    Every host also trusts every other host's key (via
    `programs.ssh.knownHosts`), as `<hostName>` and `<hostName>.local`.

    ## Usage

      den.schema.host.includes = [ den.batteries.ssh-host-keys ];

    Then, from the devshell, run `agenix generate` followed by `agenix rekey`.
  '';

  keyPath = "/etc/ssh/ssh_host_ed25519_key";

  pubkeyFor = host: rootPath + "/modules/hosts/${host.name}/ssh-host-key.pub";

  # Every host with a generated key
  hostsWithKeys = lib.filter (host: builtins.pathExists (pubkeyFor host)) (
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
        publicKeyFile = pubkeyFor host;
      }
    ) hostsWithKeys
  );

  hostAspect = { host, ... }: {
    name = "ssh-host-keys/${host.name}";
    ${host.class}.config = lib.mkMerge [
      {
        age.secrets.ssh-host-key = {
          rekeyFile = rootPath + "/modules/hosts/${host.name}/ssh-host-key.age";
          # Defined by the agenix-host battery
          generator.script = "ssh-key";
          settings.comment = "root@${host.hostName}";
          path = keyPath;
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
            path = keyPath;
            type = "ed25519";
          }
        ];
      })
    ];
  };
in
{
  den.batteries.ssh-host-keys = {
    inherit description;
    includes = [ hostAspect ];
  };
}
