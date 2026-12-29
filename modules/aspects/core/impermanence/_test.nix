{ impermanence }:
{ lib, ... }:
let
  device = "/dev/vda";
  subvolume = name: {
    inherit device;
    fsType = "btrfs";
    options = [ "subvol=${name}" ];
    # The VM's filesystems override the ones that ./_module.nix sets this on
    neededForBoot = true;
  };

  machine =
    { config, pkgs, ... }:
    {
      imports = [
        impermanence.nixosModules.impermanence
        ./_module.nix
      ];

      virtualisation = {
        useDefaultFilesystems = false;
        rootDevice = device;
        fileSystems = {
          "/" = subvolume "root";
          "/home" = subvolume "home";
          "/persist" = subvolume "persist";
          "/cache" = subvolume "cache";
          # The VM mounts the builder's store at /nix/store, so this only has to
          # exist
          "/nix" = subvolume "nix";
        };
      };

      garden.impermanence = {
        persist = [
          { file = "/etc/machine-id"; }
          "/var/lib/nixos"
          "/var/lib/private/dynamic"
          {
            directory = "/var/lib/kept";
            user = "nobody";
            group = "nogroup";
            mode = "0700";
          }
        ];
        cache = [
          "/var/log"
          "/var/lib/dhcpcd"
        ];
        ephemeral = [
          "/var/lib/on-purpose"
          "/var/lib/systemd"
        ];
      };

      # `DynamicUser` keeps this service's state in /var/lib/private
      systemd.services.dynamic = {
        wantedBy = [ "multi-user.target" ];
        script = ''echo boot >> "$STATE_DIRECTORY/boots"'';
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          DynamicUser = true;
          StateDirectory = "dynamic";
        };
      };

      boot.initrd.systemd.services.format = {
        requiredBy = [ "wipe-root.service" ];
        before = [ "wipe-root.service" ];
        requires = [ "dev-vda.device" ];
        after = [ "dev-vda.device" ];
        unitConfig.DefaultDependencies = false;
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        script = ''
          if ! btrfs filesystem show ${device} 2>/dev/null; then
            mkfs.btrfs ${device}
            mkdir -p /format
            mount -t btrfs ${device} /format
            for name in root home persist cache nix; do
              btrfs subvolume create /format/$name
            done
            umount /format
          fi
        '';
      };

      environment.systemPackages = [
        pkgs.btrfs-progs
        (pkgs.writeShellScriptBin "check-hidden-state" config.system.preSwitchChecks.impermanence)
      ];
    };
in
{
  name = "impermanence";

  nodes = {
    trial = {
      imports = [ machine ];
      garden.impermanence.trial = true;
    };
    final = {
      imports = [ machine ];
      # On btrfs, systemd makes /var/lib/machines a subvolume, which has to be
      # deleted along with the root it's in
      systemd.tmpfiles.settings.nested."/var/lib/machines".v = { };
      garden.impermanence.ephemeral = [ "/var/lib/machines" ];
    };
  };

  testScript = ''
    def old_roots(machine):
        return machine.succeed("wipe-preview --old").split()

    start_all()
    for machine in [trial, final]:
        machine.wait_for_unit("multi-user.target")

    machine_id = trial.succeed("cat /etc/machine-id")
    assert trial.succeed("stat -c '%U %a' /var/lib/kept").strip() == "nobody 700"

    with subtest("wipe-preview lists only what isn't declared"):
        for machine in [trial, final]:
            machine.succeed(
                "echo 1 > /var/lib/kept/file",
                "echo 1 > /home/file",
                "mkdir -p /var/lib/forgotten /var/lib/on-purpose",
                "echo 1 > /var/lib/forgotten/file",
                "echo 1 > /var/lib/on-purpose/file",
            )
        preview = trial.succeed("wipe-preview").splitlines()
        print(preview)
        assert "/var/lib/forgotten/file" in preview
        for path in ["/var/lib/kept", "/var/lib/on-purpose", "/home", "/etc/machine-id", "/nix"]:
            assert not any(line.startswith(path) for line in preview), path

    before = old_roots(trial)
    final.succeed("btrfs subvolume show /var/lib/machines")
    for machine in [trial, final]:
        machine.shutdown()
        machine.start()
        machine.wait_for_unit("multi-user.target")

    with subtest("The root is wiped only once per boot"):
        for machine in [trial, final]:
            wipes = machine.succeed("journalctl -b -u wipe-root.service -o cat")
            assert wipes.count("Create subvolume") == 1, wipes

    with subtest("Only declared state survives a reboot"):
        for machine in [trial, final]:
            machine.succeed("test -e /var/lib/kept/file -a -e /home/file")
            machine.fail("test -e /var/lib/forgotten")
            machine.fail("test -e /var/lib/on-purpose")
        assert trial.succeed("cat /etc/machine-id") == machine_id
        assert trial.succeed("cat /var/lib/private/dynamic/boots").split() == ["boot", "boot"]
        assert trial.succeed("stat -c %a /var/lib/private").strip() == "700"
        assert len(trial.succeed("journalctl --list-boots --quiet").strip().splitlines()) == 2
        failed = trial.succeed("systemctl --failed --quiet --no-legend")
        assert failed.strip() == "", failed

    with subtest("A trial sets the old root aside"):
        added = set(old_roots(trial)) - set(before)
        assert len(added) == 1, added
        assert "/var/lib/forgotten/file" in trial.succeed(f"wipe-preview --old {added.pop()}")

    with subtest("Otherwise, the old root is deleted"):
        assert old_roots(final) == []

    with subtest("A switch that would hide data fails"):
        trial.succeed("check-hidden-state")
        trial.succeed(
            "umount /var/lib/kept",
            "mv /persist/var/lib/kept /persist/aside",
            "echo 1 > /var/lib/kept/file",
        )
        assert "/var/lib/kept" in trial.fail("check-hidden-state 2>&1")

    with subtest("copy-state copies it, with its owner and mode"):
        trial.succeed("copy-state", "check-hidden-state")
        trial.succeed("diff -r /var/lib/kept /persist/var/lib/kept")
        assert trial.succeed("stat -c '%U %a' /persist/var/lib/kept").strip() == trial.succeed("stat -c '%U %a' /var/lib/kept").strip()
  '';
}
