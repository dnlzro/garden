deploy("good")
reboot_until_running("good")

with subtest("After an automatic reboot, deployments keep the fallback"):
    machine.succeed("ls /sys/firmware/efi/efivars/LoaderBootCountPath-*")
    pass_a_night(5)
    for name in ["update", "good", "update"]:
        deploy(name)
        expect_fallback(generations["good"])
    reboot_until_running("update")
    assert last_working() == generations["update"]
    deploy("good")
    expect_fallback(generations["update"])
    reboot_until_running("good")

with subtest("It can reboot again into what it last tried, if that worked"):
    deploy("update")
    machine.succeed("systemctl reboot")
    wait_until_running("update")
    deploy("good")
    reboot_until_running("good")

with subtest("It doesn't restart a generation that worked before"):
    machine.succeed("touch /var/lib/offline", "systemctl reboot")
    machine.connected = False
    machine.wait_for_console_text("it worked before, so not restarting")
    machine.wait_for_unit("multi-user.target")
    before = boot_id()
    machine.sleep(20)
    assert boot_id() == before
    machine.succeed("rm /var/lib/offline", "systemctl reboot")
    wait_until_running("good")
