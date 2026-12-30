with subtest("It doesn't reboot for nothing"):
    expect_check("no reboot needed")

with subtest("On the first deployment, it can go back to what's running"):
    # The first boot had a limited number of tries. The second doesn't, like
    # a host that has never had boot-rollback.
    machine.reboot()
    machine.wait_for_unit("multi-user.target")
    machine.fail("ls /sys/firmware/efi/efivars/LoaderBootCountPath-*")
    machine.succeed(f"rm {profiles}/last-working*")
    deploy("good")
    expect_fallback(first)

before = boot_id()

with subtest("It waits for blockers"):
    machine.succeed("echo 'a backup is running' > /run/blocker")
    expect_held("a backup is running")
    machine.succeed("rm /run/blocker")
    expect_held("couldn't check \"test\"")
    machine.succeed("touch /run/blocker")

with subtest("It doesn't reboot if it can't check who's logged in"):
    loginctl = machine.succeed("readlink -f /run/current-system/sw/bin/loginctl").strip()
    machine.succeed(f"echo 'exit 1' > /run/broken && chmod +x /run/broken && mount --bind /run/broken {loginctl}")
    machine.fail("systemctl start auto-reboot")
    machine.succeed(f"umount {loginctl}")

with subtest("It waits for whatever is blocking shutdown"):
    machine.succeed(
        "systemd-run --unit backup systemd-inhibit --what shutdown --who backup --why testing /run/current-system/sw/bin/sleep infinity"
    )
    machine.wait_until_succeeds("systemd-inhibit --list | grep backup")
    expect_held("shutdown is blocked (backup: testing)")
    machine.succeed("systemctl stop backup")

with subtest("It waits for a switch"):
    machine.succeed(
        "systemd-run --unit switch flock /run/nixos/switch-to-configuration.lock /run/current-system/sw/bin/sleep infinity"
    )
    machine.wait_until_fails("flock --nonblock /run/nixos/switch-to-configuration.lock true")
    expect_held("a switch is running")
    machine.succeed("systemctl stop switch")

with subtest("It reboots into a generation that's only set to boot next"):
    assert boot_id() == before
    machine.succeed(f"{first}/bin/switch-to-configuration test >&2")
    expect_check("no reboot needed")
    deploy("good", operation="boot")
    machine.succeed(f"{first}/bin/switch-to-configuration switch >&2")
    expect_check("no reboot needed")
    deploy("good", operation="boot")
    reboot_until_running("good")
    expect_check("no reboot needed")

with subtest("It doesn't reboot because of a test"):
    machine.succeed("test ! -e /run/boot-entries-installed")
    machine.succeed(f"{first}/bin/switch-to-configuration test >&2")
    expect_check("no reboot needed")

    # If something else is running by the time SSH and the internet work,
    # that doesn't mean that the booted generation works
    check = machine.succeed("systemctl cat boot-health | sed -n 's/^ExecStart=//p'").strip()
    machine.succeed(f"nix-env --profile {profiles}/last-working --set {generations['decoy']}")
    machine.succeed(check)
    assert last_working() == generations["decoy"]
    machine.succeed("systemctl restart systemd-bless-boot")
    assert machine.succeed("systemctl show --property ConditionResult --value systemd-bless-boot").strip() == "no"
    machine.succeed(f"{generations['good']}/bin/switch-to-configuration test >&2", check)
    assert last_working() == generations["good"]
