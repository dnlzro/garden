# Runs core.impermanence on the Aurora Installer's disk layout, and declares the
# state of Aurora and the services it turns on
{ den, lib, ... }:
{
  den.aspects.rose-linux = {
    includes = [ den.aspects.core.impermanence ];

    persist = [
      # Touch ID and the Secure Enclave's keys. The kernel driver has these
      # paths built in. It writes the files in place, so each can be kept on its
      # own.
      #
      # NOTE: Restoring these from a backup can break Touch ID until it's set up
      # again. The Secure Enclave has its own counters, which a restore doesn't
      # turn back.
      { file = "/var/lib/apple-sep-catacomb-master.bin"; }
      { file = "/var/lib/apple-sep-catacomb-owner.bin"; }
      { file = "/var/lib/apple-sep-catacomb-user.bin"; }
      { file = "/var/lib/aurora-sep-host-state.bin"; }
      { file = "/var/lib/aurora-sep-keybag.bin"; }
      { file = "/var/lib/aurora-sep-refkey.bin"; }
      # Failed Touch ID attempts, so that a restart doesn't reset the count
      { file = "/var/lib/aurora-sep-touchid-lockout.bin"; }
      # Touch ID's calibration
      {
        directory = "/var/lib/aurora-sep";
        mode = "0700";
      }
      # Copies of a damaged `aurora-sep-host-state.bin`, from before its repair
      {
        directory = "/var/lib/aurora-sep-quarantine";
        mode = "0700";
      }
      # Which finger belongs to which user
      {
        directory = "/var/lib/fprint";
        mode = "0700";
      }

      # Wi-Fi networks, including the ones synced from macOS
      {
        directory = "/etc/NetworkManager/system-connections";
        mode = "0700";
      }
      "/var/lib/NetworkManager"
      # Whether the networks from macOS have been given priorities yet
      "/var/lib/aurora-wifisync"

      {
        directory = "/var/lib/bluetooth";
        mode = "0700";
      }
      # Which Bluetooth keys were last copied from macOS
      {
        directory = "/var/lib/aurora-btsync";
        mode = "0700";
      }

      # Secure Boot keys, `aurora-control` settings, and a record that the
      # first-boot setup is done
      "/var/lib/aurora"
      # Which boot loader updates were tried, and any that finish after a reboot
      "/var/lib/aurora-stage2"
      "/var/lib/aurora-stub"

      # This Mac's own speaker tuning, made from Apple's macOS restore image
      {
        directory = "/var/lib/aurora-speaker-upgrade";
        mode = "0700";
      }
      "/etc/speakerguardd"

      "/var/lib/AccountsService"
      # Trusted Thunderbolt devices
      "/var/lib/boltd"
      # The battery's charge limit and history
      "/var/lib/upower"
      # The chosen power profile
      "/var/lib/power-profiles-daemon"
    ];

    cache = [
      # Worked out again from the speaker tuning
      "/var/lib/speakerguardd"
      # Aurora's graphics drivers for Flatpak apps
      "/var/lib/flatpak"
      # Wi-Fi and Bluetooth firmware updates, and the firmware they replaced
      {
        directory = "/var/lib/aurora-wifi-firmware";
        mode = "0700";
      }
      {
        directory = "/var/lib/aurora-rollback";
        mode = "0700";
      }
      "/var/lib/systemd/backlight"
      # Keeps the clock from starting in the past
      {
        directory = "/var/lib/systemd/timesync";
        user = "systemd-timesync";
        group = "systemd-timesync";
      }
    ];

    ephemeral = [
      # Left by Aurora's image and first-boot setup: a NixOS configuration, a
      # sudo rule, and an image marker
      "/etc/nixos"
      "/etc/sudoers.d/10-aurora-owner"
      "/usr/lib/aurora/image-format"

      "/var/lib/misc"
    ];

    nixos =
      { config, host, ... }:
      {
        # The installer only makes the `root` and `home` subvolumes. `noatime`
        # avoids Btrfs copy-on-write metadata writes on reads.
        fileSystems =
          lib.genAttrs' [ "nix" "persist" "cache" ] (
            name:
            lib.nameValuePair "/${name}" {
              inherit (config.fileSystems."/") device fsType;
              options = [
                "subvol=${name}"
                "compress=zstd:1"
                "noatime"
              ];
            }
          )
          // {
            "/".options = [ "noatime" ];
            "/home".options = [ "noatime" ];
          };

        # Aurora makes the `/dev/disk/aurora/root` link here. At the first boot,
        # it may encrypt the disk here too.
        boot.initrd.systemd.services.wipe-root.after = [ "aurora-initrd-root.service" ];

        # Aurora's own activation script skips this link at boot, since
        # /run/current-system doesn't exist yet. Its tmpfiles rule makes the
        # link later, but on an empty root, that's too late for the video
        # decoder's driver to find its firmware.
        system.activationScripts.firmwareLink = ''
          mkdir -p /lib
          ln -sfn /run/current-system/firmware /lib/firmware
        '';

        users.mutableUsers = false;
        age.secrets.daniel-password-hash.rekeyFile = host.secrets.file "daniel-password-hash";
        users.users.daniel.hashedPasswordFile = config.age.secrets.daniel-password-hash.path;
      };
  };
}
