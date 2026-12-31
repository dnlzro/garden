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
  # can, so run the login screen's Niri in a window there.
  windowed-niri = pkgs.writeShellScript "niri" ''
    if [[ $1 != --config ]]; then
      exec ${pkgs.niri}/bin/niri "$@"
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

  nodes.machine = {
    imports = [ ./_module.nix ];

    garden.login-screen = {
      enable = true;
      user = "alice";
    };
    programs.niri = {
      enable = true;
      package = niri;
    };
    hardware.graphics.enable = true;

    users.users.alice = {
      isNormalUser = true;
      password = "correct horse";
    };

    services.fprintd.enable = true;
    systemd.services.fprintd.serviceConfig.ExecStart = [
      ""
      fake-fprintd
    ];

    virtualisation.memorySize = 2048;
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
        machine.wait_until_fails("pgrep -u greeter")
        # Nothing's left holding the sensor
        machine.fail("pgrep fprintd-verify")
        machine.fail("test -e /run/login-screen/greeter/running")


    def sign_out():
        machine.succeed("loginctl terminate-user alice")
        machine.wait_until_fails("pgrep -u alice niri")


    machine.wait_for_unit("greetd.service")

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
