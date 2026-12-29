{
  garden,
  inputs,
  lib,
  ...
}:
let
  inherit (lib) mkOption types;

  absolutePath = types.strMatching "/.+" // {
    description = "absolute path";
  };

  entryType = types.either absolutePath (
    types.submodule {
      options = {
        directory = mkOption {
          type = types.nullOr absolutePath;
          default = null;
          description = "A directory to keep. Set either this or `file`.";
        };
        file = mkOption {
          type = types.nullOr absolutePath;
          default = null;
          description = ''
            A file to keep. Prefer keeping its whole directory: a program that
            saves by replacing the file can't replace one that's kept on its
            own.
          '';
        };
        user = mkOption {
          type = types.str;
          default = "root";
          description = "Who owns the directory when it's first made.";
        };
        group = mkOption {
          type = types.str;
          default = "root";
          description = "The directory's group when it's first made.";
        };
        mode = mkOption {
          type = types.str;
          default = "0755";
          description = "The directory's permissions when it's first made.";
        };
      };
    }
  );

  description = ''
    Impermanence (https://github.com/nix-community/impermanence): the host
    starts from an empty root filesystem at every boot, and keeps only the state
    that an aspect declares, so nothing builds up unnoticed.

    ## Declaring state

    An aspect declares its own state, next to the service it belongs to. Hosts
    without this aspect ignore it:

      # Can't be replaced, so it's worth backing up. Kept in /persist.
      persist = "/var/lib/my-app";

      # Can be rebuilt or downloaded again. Kept in /cache.
      cache = "/var/lib/my-app-index";

      # Wiped on purpose
      ephemeral = "/var/lib/my-app-scratch";

    Each can also be a list, and `persist` and `cache` take more than a path:

      persist = [
        { directory = "/var/lib/my-app"; mode = "0700"; }
        { file = "/etc/my-app.key"; }
      ];

    A systemd service with `DynamicUser` on keeps its state in
    `/var/lib/private`, so declare the path there.

    Passwords set with `passwd` are wiped. Each user who logs in with a password
    needs it in the config, such as with
    `users.users.<name>.hashedPasswordFile`.

    ## Catching forgotten state

    - The build fails if a systemd service's state directory, a path in a
      tmpfiles rule, or a user's home is in `/var/lib` or `/srv`, and nothing
      declares it.
    - Some services make their folders in ways that Nix can't see. On the host,
      `sudo wipe-preview` lists the undeclared files that the next boot would
      delete.
    - A switch fails if a path to keep already has files, but no copy in
      `/persist` or `/cache` yet, since keeping the path would hide those files.
      Stop the service, copy the files with `sudo copy-state`, then switch again.
      If the host doesn't have `copy-state` yet, run `nixos-rebuild build`, then
      `sudo ./result/sw/bin/copy-state`.

    ## Disk layout

    The root filesystem must be btrfs, mounted from a subvolume named `root`.
    `/nix`, `/home`, `/persist`, and `/cache` each need a mount of their own,
    such as another subvolume. `/home` isn't wiped.

    ## Trying it on a host

    Start with the host's `core.impermanence.trial` setting on, so that old
    roots are set aside instead of deleted. `sudo wipe-preview --old` lists the
    old roots, and `sudo wipe-preview --old <name>` lists the undeclared files
    in one of them.

    To skip the wipe for one boot, add `impermanence.skip` to the kernel's
    command line in the boot menu.
  '';
in
{
  flake-file.inputs.impermanence.url = "github:nix-community/impermanence";

  den.attributes = {
    persist = {
      description = ''
        State that can't be replaced, which `core.impermanence` keeps across
        reboots in `/persist`. It's what a backup should cover.
      '';
      type = entryType;
    };
    cache = {
      description = ''
        State that can be rebuilt, which `core.impermanence` keeps across reboots
        in `/cache`, so it doesn't have to be. Backups can skip it.
      '';
      type = entryType;
    };
    ephemeral = {
      description = ''
        State that `core.impermanence` wipes on purpose, so its checks don't
        report it.
      '';
      type = absolutePath;
    };
  };

  den.aspects.core.impermanence = {
    inherit description;

    settings.trial = mkOption {
      type = types.bool;
      default = false;
      description = ''
        Whether to set old roots aside instead of deleting them, and to give a
        root shell on the console, without asking for a password, if booting
        fails in the initrd. Turn it off once the host is known to keep
        everything it needs. The next boot then deletes the old roots.
      '';
    };

    persist = [
      # The journal files its logs under it, and NetworkManager makes its DHCPv6
      # ID from it
      { file = "/etc/machine-id"; }
      # UIDs and GIDs that NixOS has handed out
      "/var/lib/nixos"
    ];

    cache = [
      "/var/log"
      "/var/lib/dhcpcd"
      "/var/lib/lastlog"
      "/var/lib/systemd/coredump"
      # Whether wireless devices are turned off
      "/var/lib/systemd/rfkill"
      # When each timer last ran
      "/var/lib/systemd/timers"
    ];

    ephemeral = [
      # NixOS and systemd make these again, except for the `-` backups that
      # commands like `useradd` leave
      "/etc/.clean"
      "/etc/.pwd.lock"
      "/etc/.updated"
      "/etc/NIXOS"
      "/etc/group"
      "/etc/group-"
      "/etc/passwd"
      "/etc/passwd-"
      "/etc/shadow"
      "/etc/shadow-"
      "/etc/subgid"
      "/etc/subgid-"
      "/etc/subuid"
      "/etc/subuid-"
      # Left by systemd-boot's installer. NixOS doesn't use it to name its boot
      # entries.
      "/etc/kernel/entry-token"
      "/etc/resolv.conf"
      "/etc/resolv.conf.bak"
      "/root/.bash_history"
      "/root/.cache"
      "/root/.lesshst"
      "/root/.nix-channels"
      "/root/.nix-defexpr"
      "/root/.nix-profile"
      "/var/.updated"
      "/var/cache"
      "/var/db/sudo/lectured"
      "/var/lib/logrotate.status"
      "/var/lib/systemd/catalog"
      "/var/lib/systemd/linger"
      "/var/lib/systemd/random-seed"
      "/var/tmp"
    ];

    nixos =
      {
        host,
        persist,
        cache,
        ephemeral,
        ...
      }:
      {
        imports = [
          (garden.lib.requireInput "impermanence" "core.impermanence").nixosModules.impermanence
          ./_module.nix
        ];

        garden.impermanence = {
          inherit persist cache ephemeral;
          inherit (host.settings.core.impermanence) trial;
        };
      };
  };

  perSystem =
    { pkgs, ... }:
    lib.optionalAttrs (inputs ? impermanence) {
      checks = lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        impermanence = pkgs.testers.runNixOSTest (import ./_test.nix { inherit (inputs) impermanence; });
      };
    };

  garden.optionalInputs.impermanence.leavesOut = [ "the test for `core.impermanence`" ];
}
