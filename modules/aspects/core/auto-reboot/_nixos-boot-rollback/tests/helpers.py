# Runs at the start of every test, after ./default.nix sets `generations`

profiles = "/nix/var/nix/profiles"

def deploy(name, operation="switch"):
    # Like comin, use another profile, and delete the others next to it,
    # apart from links to the running generation. A broken generation's
    # switch can fail, after installing its boot entry.
    path = generations[name]
    machine.succeed(
        f"mkdir -p {profiles}/system-profiles",
        f"nix-env --profile {profiles}/system-profiles/comin --set {path}",
        f"""
          cd {profiles}/system-profiles
          for link in *; do
            case $(readlink "$link") in "$(readlink -f /run/booted-system)") continue ;; esac
            [ "$link" = comin ] || [ "$link" = "$(readlink comin)" ] || rm "$link"
          done
        """,
        f"{path}/bin/switch-to-configuration {operation} >&2 || true",
    )
    if operation == "switch":
        assert generation("current") == name

def generation(which):
    return machine.succeed(f"cat /run/{which}-system/etc/generation").strip()

def last_working():
    return machine.succeed(f"readlink -f {profiles}/last-working").strip()

def expect_fallback(path):
    assert last_working() == path
    entry = machine.succeed("sed -n 's/^default //p' /boot/loader/loader.conf").strip()
    machine.succeed(f"grep -F 'init={path}/init ' '/boot/loader/entries/{entry}'")

def boot_id():
    return machine.succeed("cat /proc/sys/kernel/random/boot_id")

def running_entry():
    return machine.succeed("tail -c +5 /sys/firmware/efi/efivars/LoaderEntrySelected-* | tr -d '\\0'").strip()

def pass_a_night(days):
    # Like nix-optimise, touch the running generation, on a later date.
    # That changes the name of its boot entry in the next deployment.
    booted = machine.succeed("readlink -f /run/booted-system").strip()
    machine.succeed(
        f"date -s '+{days} days'",
        f"unshare --mount sh -c 'mount -o remount,rw /nix/store && touch -d @1 {booted}'",
    )

def expect_check(text, fails=False):
    # Not by unit: the journal can miss which unit a line is from if the
    # script exits right after it
    cursor = machine.succeed("journalctl --sync; journalctl -n 1 -o cat --show-cursor | sed -n 's/^-- cursor: //p'").strip()
    (machine.fail if fails else machine.succeed)("systemctl start auto-reboot")
    log = machine.succeed(f"journalctl --sync; journalctl -t auto-reboot --after-cursor '{cursor}' -o cat")
    assert text in log, log

def expect_held(reason):
    expect_check(f"not rebooting this time: {reason}")

def wait_until_running(name):
    machine.connected = False
    machine.wait_for_console_text(f"now running: {name}")
    machine.wait_for_unit("multi-user.target")
    assert generation("booted") == name
    assert generation("current") == name

def reboot_until_running(name):
    machine.succeed("systemctl start --no-block auto-reboot")
    wait_until_running(name)

machine.start(allow_reboot=True)
machine.wait_for_unit("systemd-bless-boot.service")

# As on a host that used `nixos-rebuild` before comin, give the other
# profile the highest generation number
first = machine.succeed("readlink -f /run/current-system").strip()
for path in [generations["decoy"], first] * 10 + [generations["decoy"]]:
    machine.succeed(f"nix-env --profile {profiles}/system --set {path}")
