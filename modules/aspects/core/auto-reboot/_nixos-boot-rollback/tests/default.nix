# Separate tests, so they can run in parallel
{ pkgs }:
let
  inherit (pkgs) lib;

  base =
    { pkgs, ... }:
    {
      imports = [ ../auto-reboot ];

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
      services.auto-reboot = {
        enable = true;
        time = "2000-01-01";
        blockers.test = lib.getExe (pkgs.writeShellScriptBin "test-blocker" "cat /run/blocker");
        waitMinutes = 0;
      };
      services.boot-rollback = {
        healthUrls = lib.mkDefault [ "file:///run/online" ];
        healthSeconds = lib.mkDefault 30;
        tries = 2;
      };

      # The test starts this more often than systemd allows by default
      systemd.services.auto-reboot.startLimitIntervalSec = 0;

      # Stands in for the internet, and for whatever the blocker checks
      systemd.services.online = {
        wantedBy = [ "multi-user.target" ];
        before = [ "boot-health.service" ];
        restartIfChanged = false;
        script = ''
          [[ -e /var/lib/offline ]] || touch /run/online
          touch /run/blocker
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

  broken = {
    environment.etc.broken.text = "";
    services.boot-rollback.healthSeconds = 5;
  };

  failures = {
    no-network = {
      reason = "the internet is unreachable";
      module = {
        imports = [ broken ];
        services.boot-rollback.healthUrls = [ "file:///nonexistent" ];
        # Otherwise, SSH could be what isn't working yet
        systemd.services.boot-health.after = [ "sshd.service" ];
      };
    };
    no-ssh = {
      reason = "SSH isn't listening";
      module = {
        imports = [ broken ];
        systemd.services.sshd.serviceConfig.ExecStart = lib.mkForce "/bin/false";
      };
    };
    broken-initrd = {
      reason = "Kernel panic";
      module.boot.initrd.systemd.services.broken = {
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
  };

  generations = lib.mapAttrs (_: failure: failure.module) failures // {
    good = { };
    update = { };
    # Never deployed, but has a higher number than the others
    decoy = { };
  };

  # The generations are variants of one machine, rather than machines of their
  # own, and every test has them all. That way, the tests share one disk image.
  machine =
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

  makeTest =
    name: script:
    pkgs.testers.runNixOSTest {
      inherit name;
      nodes = { inherit machine; };
      testScript =
        { nodes, ... }:
        lib.concatStringsSep "\n" [
          "generations = ${
            builtins.toJSON (lib.mapAttrs (_: toplevel: "${toplevel}") nodes.machine.system.build.toplevels)
          }"
          (builtins.readFile ./helpers.py)
          script
        ];
    };
  # Every VM has auto-reboot too, so check that boot-rollback evaluates alone
  alone = pkgs.nixos {
    imports = [ ../boot-rollback ];
    services.boot-rollback.enable = true;
    services.openssh.enable = true;
    boot.loader.systemd-boot.enable = true;
    fileSystems."/" = {
      device = "/dev/vda";
      fsType = "ext4";
    };
    system.stateVersion = lib.trivial.release;
  };
in
{
  boot-rollback-alone = pkgs.writeText "boot-rollback-alone" (
    builtins.unsafeDiscardStringContext alone.config.system.build.toplevel.drvPath
  );
}
// lib.mapAttrs makeTest (
  {
    auto-reboot-scheduling = builtins.readFile ./scheduling.py;
    boot-rollback-fallback = builtins.readFile ./fallback.py;
  }
  // lib.mapAttrs' (
    name: failure:
    lib.nameValuePair "boot-rollback-${name}" ''
      name = ${builtins.toJSON name}
      reason = ${builtins.toJSON failure.reason}
      ${builtins.readFile ./failure.py}
    ''
  ) failures
)
