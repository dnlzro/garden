{
  aspectPath,
  den,
  garden,
  lib,
  ...
}:
let
  inherit (lib) mkOption types;
  inherit (den.lib.policy) pipe;

  description = ''
    SSH trust across the fleet: the Den attributes that hosts and users emit
    their public SSH keys under, and the policies that collect them from
    every host and user.

    - ssh-host-keys: secrets.ssh-keys.hosts emits each host's key.
      secrets.ssh-keys.hosts (known hosts, and logging into hosts without
      users as root) and services.pangolin-cli read them.
    - ssh-user-keys: secrets.ssh-keys.users emits each user's key. core.sshd
      authorizes them for root.

    Consumers include this aspect to get the keys of the whole fleet.
    Producers don't need to.
  '';
in
{
  # What the producers emit, also read directly by what's built outside Den
  # (the installer image and Oracle Cloud's VMs). A key that hasn't been
  # generated yet is null, and left out of SSH trust.
  garden.lib.ssh = rec {
    hostKey = host: {
      inherit (host) name hostName system;
      publicKeyFile = if builtins.pathExists host.keys.ssh.pub then host.keys.ssh.pub else null;
      rootOnly = host.users == { };
    };

    userKey = user: if builtins.pathExists user.keys.ssh.pub then user.keys.ssh.pub else null;

    # Only the host keys that have been generated
    generated = lib.filter (key: key.publicKeyFile != null);

    # Den collects a host's own value first, so consumers sort what they
    # collect, for every host to list keys in the same order.
    #
    # Host keys go in den.hosts' order: by system, then by name
    sortHostKeys = lib.sort (
      a: b: if a.system != b.system then a.system < b.system else a.name < b.name
    );
    # User keys, once each, by path
    sortUserKeys = keys: lib.sort (a: b: toString a < toString b) (lib.unique keys);

    # Every user's key, for what's built outside Den
    userKeys = sortUserKeys (lib.filter (key: key != null) (map userKey garden.users));
  };

  den.attributes.ssh-host-keys = {
    description = ''
      A host's public SSH host key, with the names it's reached by. Each host
      emits its own (see secrets.ssh-keys.hosts), even before its key is
      generated, so consumers know every host's name. Consumers should sort
      them (see garden.lib.ssh.sortHostKeys), and trust only the generated
      ones (garden.lib.ssh.generated).
    '';
    type = types.submodule {
      options = {
        name = mkOption {
          type = types.str;
          description = "The host's name in this flake.";
        };
        hostName = mkOption {
          type = types.str;
          description = "The host's network name (`<hostName>` and `<hostName>.local`).";
        };
        system = mkOption {
          type = types.str;
          description = "The host's system, like aarch64-linux, which keys are sorted by first (see garden.lib.ssh.sortHostKeys).";
        };
        publicKeyFile = mkOption {
          type = types.nullOr types.path;
          description = "The host's public key (`ssh-host-key.pub`), or null until it's generated.";
        };
        rootOnly = mkOption {
          type = types.bool;
          description = "Whether the host has no users, so SSH should log in as root (see core.sshd).";
        };
      };
    };
  };

  den.attributes.ssh-user-keys = {
    description = ''
      A user's public SSH key (`ssh-key.pub`). Each user emits their own on
      each host they're on (see secrets.ssh-keys.users), once it's generated,
      so consumers should drop duplicates (see garden.lib.ssh.sortUserKeys).
    '';
    type = types.path;
  };

  den.policies.ssh-host-keys-from-fleet =
    { host, ... }:
    [
      (pipe.from "ssh-host-keys" [
        (pipe.collectAll ({ host, ... }: true))
      ])
    ];

  den.policies.ssh-user-keys-from-fleet =
    { host, ... }:
    [
      (pipe.from "ssh-user-keys" [
        (pipe.collectAll ({ user, ... }: true))
      ])
    ];

  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = [
      den.policies.ssh-host-keys-from-fleet
      den.policies.ssh-user-keys-from-fleet
    ];
  };
}
