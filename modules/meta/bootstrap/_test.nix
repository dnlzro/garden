{ pkgs, ... }:
let
  # The same strict mode as the bootstrap
  layOut = pkgs.writeShellApplication {
    name = "lay-out";
    text = ''
      die() {
        echo "$1" >&2
        exit 1
      }
    ''
    + builtins.readFile ./impermanence.bash
    + ''
      withTop /dev/vdb makeSubvolumes persist cache
      withTop /dev/vdb makeNixSubvolume
    '';
  };
in
{
  name = "bootstrap-impermanence";

  nodes.machine = {
    virtualisation.emptyDiskImages = [ 512 ];
    boot.supportedFilesystems.btrfs = true;
    environment.systemPackages = [ layOut ];
  };

  testScript = ''
    machine.wait_for_unit("multi-user.target")
    machine.succeed(
        "mkfs.btrfs /dev/vdb",
        "mkdir /top",
        "mount /dev/vdb /top",
        "btrfs subvolume create /top/root",
        "mkdir -p /top/root/nix/store/package /top/root/nix/var /top/root/etc /top/root/var/empty",
        "echo 1 > /top/root/nix/store/package/file",
        "echo 1 > /top/root/etc/file",
        "chattr +i /top/root/var/empty",
        # systemd makes some folders subvolumes, which a snapshot leaves empty
        "btrfs subvolume create /top/root/var/tmp",
    )

    with subtest("Lays out the disk, and leaves the root alone"):
        machine.succeed("lay-out")
        assert machine.succeed("ls -A /top").split() == ["cache", "nix", "persist", "root"]
        assert machine.succeed("ls -A /top/nix").split() == ["store", "var"]
        machine.succeed("diff -r /top/root/nix /top/nix", "test -e /top/root/etc/file")

    with subtest("Running it again picks up changes to /nix, and keeps /persist"):
        machine.succeed(
            "echo 1 > /top/persist/file",
            "echo 2 > /top/root/nix/store/package/file",
            "lay-out",
            "diff -r /top/root/nix /top/nix",
            "test -e /top/persist/file",
        )

    with subtest("Fails without a root subvolume, and cleans up"):
        machine.succeed("mv /top/root /top/other")
        machine.fail("lay-out")
        machine.succeed("umount /top")
        machine.fail("findmnt /dev/vdb")
  '';
}
