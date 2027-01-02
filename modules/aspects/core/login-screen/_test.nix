# Signs in for real, through greetd and PAM, with a stand-in for the fingerprint
# sensor
{ pkgs }:
let
  fake-fprintd =
    pkgs.writers.writePython3 "fake-fprintd"
      {
        libraries = p: [
          p.dbus-python
          p.pygobject3
        ];
        flakeIgnore = [
          "E302"
          "E305"
          "E501"
          "E704"
          "N802"
        ];
      }
      ''
        import os
        import dbus
        import dbus.service
        from dbus.mainloop.glib import DBusGMainLoop
        from gi.repository import GLib

        DEVICE = "net.reactivated.Fprint.Device"
        TOUCH = "/run/fake-touch"

        class Manager(dbus.service.Object):
            @dbus.service.method("net.reactivated.Fprint.Manager", out_signature="o")
            def GetDefaultDevice(self):
                return "/net/reactivated/Fprint/Device/0"

        class Device(dbus.service.Object):
            owner = None
            verifying = False

            def say(self, *words):
                print(*words, flush=True)

            @dbus.service.method(DEVICE, in_signature="s", sender_keyword="sender")
            def Claim(self, user, sender):
                if self.owner:
                    raise dbus.DBusException("already claimed", name="net.reactivated.Fprint.Error.AlreadyInUse")
                self.owner = sender
                self.say("claimed for", user)
                self.watch = bus.watch_name_owner(sender, lambda new: new or self.free())

            def free(self):
                self.owner = None
                self.verifying = False
                self.say("released")

            @dbus.service.method(DEVICE)
            def Release(self): self.free()

            @dbus.service.method(DEVICE, in_signature="s", out_signature="as")
            def ListEnrolledFingers(self, user): return ["right-index-finger"]

            @dbus.service.method(DEVICE, in_signature="s")
            def VerifyStart(self, finger): self.verifying = True

            @dbus.service.method(DEVICE)
            def VerifyStop(self): self.verifying = False

            @dbus.service.signal(DEVICE, signature="sb")
            def VerifyStatus(self, result, done): pass

            @dbus.service.method("org.freedesktop.DBus.Properties", in_signature="s", out_signature="a{sv}")
            def GetAll(self, interface): return {"scan-type": "press", "finger-present": False}

            @dbus.service.signal("org.freedesktop.DBus.Properties", signature="sa{sv}as")
            def PropertiesChanged(self, interface, changed, invalidated): pass

            def poll(self):
                if self.verifying and os.path.exists(TOUCH):
                    result = open(TOUCH).read().strip()
                    os.remove(TOUCH)
                    self.PropertiesChanged(DEVICE, {"finger-present": True}, [])
                    GLib.timeout_add(300, self.finish, result)
                return True

            def finish(self, result):
                self.VerifyStatus(result, True)
                self.PropertiesChanged(DEVICE, {"finger-present": False}, [])

        DBusGMainLoop(set_as_default=True)
        bus = dbus.SystemBus()
        name = dbus.service.BusName("net.reactivated.Fprint", bus)
        manager = Manager(bus, "/net/reactivated/Fprint/Manager")
        device = Device(bus, "/net/reactivated/Fprint/Device/0")
        GLib.timeout_add(50, device.poll)
        GLib.MainLoop().run()
      '';

  # Niri doesn't draw on a virtual machine's screen, since that has no GPU. Sway
  # can, so run Niri in a window there.
  session-config = pkgs.writeText "session.kdl" ''
    // The same as in ../../apps/niri/config.kdl
    input {
        disable-power-key-handling
    }
    binds {
        XF86PowerOff repeat=false {
            press { spawn "lock-screen" "--held"; }
            release { spawn-sh "touch $XDG_RUNTIME_DIR/lock-screen/released"; }
        }
    }
  '';
  windowed-niri = pkgs.writeShellScript "niri" ''
    if [[ $1 != --config && $1 != --session ]]; then
      exec ${pkgs.niri}/bin/niri "$@"
    fi
    if [[ $1 == --session ]]; then
      # That always draws on the screen, so do the rest of what it does
      set -- --config ${session-config} -- systemctl --user import-environment WAYLAND_DISPLAY NIRI_SOCKET
    fi
    config=$XDG_RUNTIME_DIR/sway-config
    cat > "$config" <<EOF
    xwayland disable
    default_border none
    exec "${pkgs.niri}/bin/niri $*; ${pkgs.sway}/bin/swaymsg exit"
    EOF
    export WLR_RENDERER_ALLOW_SOFTWARE=1
    exec ${pkgs.sway}/bin/sway --config "$config"
  '';
  niri = pkgs.symlinkJoin {
    inherit (pkgs.niri) pname version meta;
    paths = [ pkgs.niri ];
    postBuild = ''
      rm $out/bin/niri
      cp ${windowed-niri} $out/bin/niri
    '';
    passthru = { inherit (pkgs.niri) providedSessions; };
  };
in
{
  name = "login-screen";

  # It takes about 6 minutes in CI. Each wait can take 15 by default.
  globalTimeout = 15 * 60;

  nodes.machine = {
    imports = [
      ./_module.nix
      ../wayland-session/_lock.nix
    ];

    garden.login-screen.user = "alice";
    programs.niri = {
      enable = true;
      package = niri;
    };
    # Off in apps.niri too. It would outlive the login screen.
    services.gnome.gnome-keyring.enable = false;
    hardware.graphics.enable = true;

    users.users.alice = {
      isNormalUser = true;
      password = "correct horse";
    };

    # Since Sway starts it here
    systemd.user.services.niri.serviceConfig = {
      ExecStart = [
        ""
        "${niri}/bin/niri --session"
      ];
      NotifyAccess = "all";
    };

    # Instead of sleeping, note whether the screen was locked by then
    systemd.services.systemd-suspend.serviceConfig.ExecStart = [
      ""
      (pkgs.writeShellScript "pretend-to-sleep" ''
        if [[ -e /run/user/1000/lock-screen/locked ]]; then
          echo locked > /run/slept
        else
          echo unlocked > /run/slept
        fi
      '')
    ];

    services.fprintd.enable = true;
    systemd.services.fprintd.serviceConfig.ExecStart = [
      ""
      fake-fprintd
    ];

    virtualisation.memorySize = 2048;

    # The same as on rose-linux. Tests print every kernel message, so a driver that
    # loads late would write on the console behind the login screen.
    boot.consoleLogLevel = pkgs.lib.mkForce 3;
  };

  testScript = ''
    import time


    def touch(result):
        # Moved into place, so it's never read while it's empty
        machine.succeed(f"echo {result} > /run/touch && mv /run/touch /run/fake-touch")


    def wait_for_screen():
        machine.wait_for_file("/run/login-screen/greeter/running")
        machine.wait_until_succeeds("pgrep -u greeter quickshell")
        # The sensor is waiting for a finger
        machine.wait_until_succeeds("pgrep -f 'fprintd-verify.*alice'")
        time.sleep(3)


    def signed_in():
        machine.wait_until_succeeds("systemctl --user -M alice@ is-active niri.service", 60)
        # The desktop takes over before the login screen closes
        machine.succeed("pgrep -u greeter quickshell")
        machine.succeed("grep -x tty7 /sys/class/tty/tty0/active")
        # Niri's bar starts with the login screen's colour
        machine.succeed("grep -x '#111111' /run/user/1000/login-desk")
        machine.wait_until_fails("pgrep -u greeter", 30)
        machine.succeed("systemctl --user -M alice@ is-active niri.service")
        # Nothing's left holding the sensor
        machine.fail("pgrep fprintd-verify")
        machine.fail("test -e /run/login-screen/greeter/running")
        # Nothing's on the console behind it
        machine.fail("grep -q '[^ ]' /dev/vcs1")


    def sign_out():
        machine.succeed("loginctl terminate-user alice")
        machine.wait_until_fails("pgrep -u alice niri")


    machine.wait_for_unit("greetd.service")
    machine.succeed("echo 'echo noise' > /home/alice/.bash_profile")

    with subtest("Only the login screen can cancel Touch ID"):
        wait_for_screen()
        machine.screenshot("waiting")
        machine.fail("su alice -s /bin/sh -c 'printf x > /run/login-screen/cancel'")

    with subtest("A wrong password doesn't sign in"):
        machine.send_chars("wrong horse\n")
        machine.sleep(1)
        machine.screenshot("checking")
        machine.wait_until_succeeds("journalctl -b | grep 'authentication failure.*alice'")
        machine.sleep(6)
        machine.fail("pgrep -u alice niri")

    with subtest("The right password signs in while the sensor is waiting"):
        wait_for_screen()
        machine.send_chars("correct horse\n")
        signed_in()
        sign_out()

    LOCKED = "/run/user/1000/lock-screen/locked"


    def lock():
        machine.succeed("systemd-run --user -M alice@ --collect --unit lock /run/current-system/sw/bin/lock-screen")
        machine.wait_for_file(LOCKED, 20)
        machine.wait_until_succeeds("pgrep -u alice fprintd-verify")
        time.sleep(2)


    def unlocked():
        machine.wait_until_fails("systemctl --user -M alice@ is-active lock", 20)
        machine.fail(f"test -e {LOCKED}")
        machine.fail("pgrep fprintd-verify")
        # Niri has to agree
        machine.wait_until_succeeds("journalctl -b | grep 'niri.*unlock'", 5)


    with subtest("A password unlocks the screen, but not a wrong one"):
        wait_for_screen()
        machine.send_chars("correct horse\n")
        signed_in()
        time.sleep(4)
        machine.screenshot("session")
        lock()
        machine.screenshot("locked")
        machine.send_chars("wrong horse\n")
        machine.sleep(1)
        machine.screenshot("lock-checking")
        machine.sleep(5)
        machine.succeed(f"test -e {LOCKED}")
        machine.send_chars("correct horse\n")
        unlocked()
        machine.screenshot("unlocked")

    with subtest("A finger unlocks the screen, but not a wrong one"):
        lock()
        touch("verify-no-match")
        machine.sleep(4)
        machine.succeed(f"test -e {LOCKED}")
        touch("verify-unknown-error")
        machine.sleep(3)
        touch("verify-match")
        unlocked()

    with subtest("Too many wrong fingers leave the password"):
        lock()
        for _ in range(3):
            touch("verify-no-match")
            machine.wait_until_fails("test -e /run/fake-touch")
            machine.sleep(3)
        machine.fail("pgrep fprintd-verify")
        machine.send_chars("correct horse\n")
        unlocked()

    with subtest("The screen stays locked after a crash"):
        lock()
        for _ in range(5):
            machine.succeed("pkill -KILL -u alice quickshell")
            machine.succeed(f"test -e {LOCKED}")
            machine.sleep(3)
        machine.screenshot("lock-restarted")
        touch("verify-match")
        unlocked()

    with subtest("The power button locks, but its press doesn't unlock"):
        machine.succeed("rm -rf /run/user/1000/lock-screen/released")
        machine.send_monitor_command("sendkey power 2000")
        machine.wait_for_file(LOCKED, 2)
        machine.fail("test -e /run/user/1000/lock-screen/released")
        machine.fail("pgrep fprintd-verify")
        machine.wait_for_file("/run/user/1000/lock-screen/released", 5)
        machine.wait_until_succeeds("pgrep fprintd-verify", 2)
        touch("verify-match")
        machine.wait_until_fails(f"test -e {LOCKED}", 20)
        machine.sleep(2)
        machine.fail("pgrep -u alice -f lock-screen")

    with subtest("The screen can lock again while it's unlocking"):
        lock()
        touch("verify-match")
        machine.wait_until_fails(f"test -e {LOCKED}", 20)
        machine.succeed("systemd-run --user -M alice@ --collect --unit again /run/current-system/sw/bin/lock-screen")
        machine.wait_until_fails("systemctl --user -M alice@ is-active lock", 20)
        machine.wait_for_file(LOCKED, 20)
        machine.sleep(2)

    with subtest("The machine sleeps after a while"):
        machine.succeed("rm -f /run/slept")
        machine.wait_for_file("/run/slept", 45)
        machine.succeed("grep -x locked /run/slept")
        machine.send_chars("correct horse\n")
        machine.wait_until_fails("systemctl --user -M alice@ is-active again", 20)
        # It doesn't sleep once it's unlocked
        machine.succeed("rm /run/slept")
        machine.sleep(35)
        machine.fail("test -e /run/slept")

    with subtest("The screen locks before the machine sleeps"):
        machine.succeed("systemd-run --user -M alice@ --collect --unit lock /run/current-system/sw/bin/lock-on-sleep")
        machine.sleep(1)
        machine.succeed("systemctl suspend")
        machine.wait_for_file("/run/slept", 20)
        machine.succeed("grep -x locked /run/slept")
        machine.send_chars("correct horse\n")
        machine.wait_until_fails(f"test -e {LOCKED}", 20)
        machine.fail("pgrep fprintd-verify")
        sign_out()

    with subtest("A session that crashes right away leads back to the login screen"):
        wait_for_screen()
        before = machine.succeed("pgrep -u greeter quickshell").strip()
        machine.succeed("mv /home/alice/.bash_profile /home/alice/profile")
        machine.succeed("echo 'exit 1' > /home/alice/.bash_profile")
        machine.send_chars("correct horse\n")
        machine.wait_until_fails(f"test -e /proc/{before}", 30)
        machine.succeed("mv /home/alice/profile /home/alice/.bash_profile")
        wait_for_screen()
        machine.succeed("grep -x tty1 /sys/class/tty/tty0/active")
        machine.screenshot("after-crash")

    with subtest("The wrong finger doesn't sign in"):
        wait_for_screen()
        touch("verify-no-match")
        machine.sleep(1)
        machine.screenshot("mismatch")
        machine.sleep(3)
        machine.fail("pgrep -u alice niri")

    with subtest("The sensor recovers from an error"):
        touch("verify-unknown-error")
        machine.sleep(2)

    with subtest("The right finger signs in"):
        wait_for_screen()
        touch("verify-match")
        signed_in()
        sign_out()

    with subtest("Too many wrong fingers leave the password"):
        wait_for_screen()
        for _ in range(3):
            touch("verify-no-match")
            machine.wait_until_fails("test -e /run/fake-touch")
            machine.sleep(3)
        machine.wait_until_fails("pgrep fprintd-verify")
        machine.screenshot("only-password")
        machine.send_chars("correct horse\n")
        signed_in()
        sign_out()

    with subtest("A crash leaves a text login"):
        wait_for_screen()
        machine.succeed("pkill -KILL -u greeter quickshell")
        machine.wait_until_tty_matches("1", "login:")
        machine.screenshot("crashed")
        machine.send_chars("alice\n")
        machine.wait_until_tty_matches("1", "Password:")
        machine.send_chars("correct horse\n")
        machine.wait_until_succeeds("systemctl --user -M alice@ is-active niri.service", 60)
  '';
}
