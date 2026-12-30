# Runs once for each broken generation. ./default.nix sets its `name`, and the
# `reason` it should fail for.

deploy("good")
reboot_until_running("good")

with subtest(f"After two tries at {name}, it goes back to the last one that worked"):
    entry = running_entry()
    pass_a_night(1)
    deploy(name)
    print(machine.succeed("cat /boot/loader/loader.conf; ls /boot/loader/entries"))
    machine.fail(f"test -e /boot/loader/entries/{entry}")
    machine.succeed("systemctl start --no-block auto-reboot")
    machine.wait_for_console_text(reason)
    wait_until_running("good")
    machine.succeed("ls /boot/loader/entries | grep -F '+0-2.conf'")
    before = boot_id()
    # As if someone else had rebooted into it
    machine.succeed("rm /var/lib/auto-reboot/attempted")
    expect_check(f"{generations[name]} didn't work", fails=True)

with subtest(f"It doesn't reboot into {name} again"):
    machine.succeed("rm /boot/loader/entries/*+0-2.conf")
    deploy(name)
    machine.succeed("ls /boot/loader/entries | grep -F '+2.conf'")
    expect_check("already rebooted for this", fails=True)
    assert boot_id() == before
    deploy("good")
    expect_check("no reboot needed")
