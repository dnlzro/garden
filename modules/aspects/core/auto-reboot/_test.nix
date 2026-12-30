{ lib, ... }:
let
  idle.deployer.deployment = {
    status = "done";
    operation = "switch";
  };

  base =
    { pkgs, ... }:
    {
      imports = [ ./_module.nix ];

      virtualisation = {
        useBootLoader = true;
        useEFIBoot = true;
      };
      boot.loader = {
        systemd-boot.enable = true;
        efi.canTouchEfiVariables = true;
        timeout = lib.mkForce 0;
      };
      system.switch.enable = true;
      nix.enable = true;
      environment.etc."machine-id".text = "1234567890abcdef1234567890abcdef\n";

      services.openssh.enable = true;
      garden.auto-reboot = {
        time = "2000-01-01";
        comin = pkgs.writeShellScriptBin "comin" "cat /run/comin.json";
        healthUrls = lib.mkDefault [ "file:///run/online" ];
        requiredUrls = [ "file:///run/online" ];
        waitMinutes = 0;
        healthMinutes = 1;
        tries = 2;
      };

      # The test starts this more often than systemd allows by default
      systemd.services.auto-reboot.startLimitIntervalSec = 0;

      # Stands in for the internet, and for comin's status
      systemd.services.online = {
        wantedBy = [ "multi-user.target" ];
        before = [ "boot-health.service" ];
        restartIfChanged = false;
        script = ''
          [[ -e /var/lib/offline ]] || touch /run/online
          echo '${builtins.toJSON idle}' > /run/comin.json
        '';
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
      };

      # Keep the test driver from connecting to a boot that's about to restart
      systemd.services.backdoor.unitConfig.ConditionPathExists = "!/run/booted-system/etc/broken";
    };

  # Each generation has its own initrd, so each needs a reboot
  generation = name: module: {
    imports = [ module ];
    environment.etc.generation.text = name;
    boot.initrd.systemd.contents."/etc/generation".text = name;

    systemd.services.report-working = {
      wantedBy = [ "multi-user.target" ];
      requires = [ "boot-complete.target" ];
      after = [
        "boot-complete.target"
        "systemd-bless-boot.service"
      ];
      restartIfChanged = false;
      # Once per boot, and not after a switch
      script = ''
        if [[ ! -e /run/reported && $(< /run/booted-system/etc/generation) == ${name} ]]; then
          echo "now running: ${name}"
          touch /run/reported
        fi
      '';
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
    };
  };

  broken.environment.etc.broken.text = "";

  generations = {
    good = { };
    update = { };
    # Never deployed, but has a higher number than the others
    decoy = { };
    no-network = {
      imports = [ broken ];
      garden.auto-reboot.healthUrls = [ "file:///nonexistent" ];
    };
    no-ssh = {
      imports = [ broken ];
      systemd.services.sshd.serviceConfig.ExecStart = lib.mkForce "/bin/false";
    };
    broken-initrd.boot.initrd.systemd.services.broken = {
      requiredBy = [ "initrd-root-fs.target" ];
      before = [ "initrd-root-fs.target" ];
      unitConfig = {
        DefaultDependencies = false;
        OnFailure = "emergency.target";
      };
      serviceConfig.Type = "oneshot";
      script = "exit 1";
    };
  };
in
{
  name = "auto-reboot";

  # The generations are variants of one machine, rather than machines of their
  # own, so the test doesn't build a disk image for each
  nodes.machine =
    { extendModules, ... }:
    let
      toplevels = lib.mapAttrs (
        name: module:
        (extendModules {
          modules = [
            (generation name module)
            { system.extraDependencies = lib.mkForce [ ]; }
          ];
        }).config.system.build.toplevel
      ) generations;
    in
    {
      imports = [ base ];
      system.extraDependencies = lib.attrValues toplevels;
      system.build = { inherit toplevels; };
    };

  testScript =
    { nodes, ... }:
    ''
      import json
      import shlex

      generations = ${
        builtins.toJSON (lib.mapAttrs (_: toplevel: "${toplevel}") nodes.machine.system.build.toplevels)
      }
      profiles = "/nix/var/nix/profiles"

      def set_comin(**state):
          status = {"deployer": {"deployment": {"status": "done", "operation": "switch"}}} | state
          machine.succeed(f"echo {shlex.quote(json.dumps(status))} > /run/comin.json")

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
          set_comin(deployer={"deployment": {"status": "done", "operation": operation, "generation": {"out_path": path}}})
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
          expect_check(f"not rebooting tonight: {reason}")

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

      with subtest("It doesn't reboot for nothing"):
          expect_check("no reboot needed")

      with subtest("On the first deployment, it can go back to what's running"):
          # The first boot had a limited number of tries. The second doesn't, like
          # a host that has never had this aspect.
          machine.reboot()
          machine.wait_for_unit("multi-user.target")
          machine.fail("ls /sys/firmware/efi/efivars/LoaderBootCountPath-*")
          machine.succeed(f"rm {profiles}/last-working*")
          deploy("good")
          expect_fallback(first)

      before = boot_id()

      with subtest("It waits for comin"):
          set_comin(builder={"is_building": True})
          expect_held("comin is busy")
          set_comin(deployer={"deployment": {"status": "failed"}})
          expect_held("comin's last deployment didn't succeed")
          machine.succeed("rm /run/comin.json")
          expect_held("comin isn't responding")
          set_comin()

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

      with subtest("It waits for the host it's reached through"):
          machine.succeed("rm /run/online")
          expect_held("file:///run/online is unreachable")
          machine.succeed("touch /run/online")

      with subtest("It reboots into a generation that's only set to boot next"):
          assert boot_id() == before
          machine.succeed(f"{first}/bin/switch-to-configuration test >&2")
          expect_check("no reboot needed")
          deploy("good", operation="boot")
          # comin's status still says to boot the other one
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

      with subtest("After an automatic reboot, deployments keep the fallback"):
          machine.succeed("ls /sys/firmware/efi/efivars/LoaderBootCountPath-*")
          machine.fail("test -e /var/lib/auto-reboot/attempted")
          pass_a_night(5)
          for name in ["update", "good", "update"]:
              deploy(name)
              expect_fallback(generations["good"])
          reboot_until_running("update")
          assert last_working() == generations["update"]
          deploy("good")
          expect_fallback(generations["update"])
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

      for days, name in enumerate(["no-network", "no-ssh", "broken-initrd"], start=1):
          with subtest(f"After two tries at {name}, it goes back to the last one that worked"):
              entry = running_entry()
              pass_a_night(days)
              deploy(name)
              print(machine.succeed("cat /boot/loader/loader.conf; ls /boot/loader/entries"))
              machine.fail(f"test -e /boot/loader/entries/{entry}")
              reboot_until_running("good")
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
    '';
}
