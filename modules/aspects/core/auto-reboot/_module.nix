# The NixOS side of core.auto-reboot. It's a plain module, so ./_test.nix can
# use it without Den.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;
  cfg = config.garden.auto-reboot;

  # Not in system-profiles, where comin would delete it
  LAST_WORKING = "/nix/var/nix/profiles/last-working";
  ATTEMPTED = "/var/lib/auto-reboot/attempted";
  INSTALLED = "/run/boot-entries-installed";
  UNPROVEN = "/run/booted-system-unproven";
  BOOT = config.boot.loader.efi.efiSysMountPoint;

  fallbackEntry = pkgs.writeShellApplication {
    name = "fallback-entry";
    runtimeInputs = [ pkgs.gnused ];
    runtimeEnv = { inherit BOOT; };
    text = builtins.readFile ./fallback-entry.bash;
  };

  linkLastWorking = pkgs.writeShellApplication {
    name = "link-last-working";
    runtimeInputs = [
      config.nix.package
      pkgs.coreutils
      pkgs.gnugrep
    ];
    runtimeEnv = { inherit BOOT LAST_WORKING; };
    text = builtins.readFile ./link-last-working.bash;
  };

  setFallbackEntry = pkgs.writeShellApplication {
    name = "set-fallback-entry";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.gnused
    ];
    runtimeEnv = { inherit BOOT INSTALLED LAST_WORKING; };
    text = builtins.readFile ./set-fallback-entry.bash;
  };
in
{
  options.garden.auto-reboot = {
    time = mkOption {
      type = types.str;
      description = "A systemd calendar time.";
    };
    comin = mkOption {
      type = types.nullOr types.package;
      default = null;
      description = "The comin package, if comin deploys to this host.";
    };
    requiredUrls = mkOption {
      type = types.listOf types.str;
      default = [ ];
      description = "URLs that must all respond before rebooting.";
    };
    healthUrls = mkOption {
      type = types.listOf types.str;
      default = [
        "https://cache.nixos.org/nix-cache-info"
        "https://github.com"
      ];
      description = "A new generation must reach one of these to count as working.";
    };
    waitMinutes = mkOption {
      type = types.ints.unsigned;
      description = "How long to wait for whatever is holding off a reboot.";
    };
    healthMinutes = mkOption {
      type = types.ints.positive;
      description = "How long a new generation has to start working.";
    };
    tries = mkOption {
      type = types.ints.positive;
      description = "How many times to try booting a new generation.";
    };
  };

  config = {
    systemd.services.auto-reboot = {
      description = "Reboot if a deployment needs it";
      startAt = cfg.time;
      restartIfChanged = false;
      serviceConfig = {
        Type = "oneshot";
        StateDirectory = "auto-reboot";
        ExecStart = lib.getExe (
          pkgs.writeShellApplication {
            name = "auto-reboot";
            runtimeInputs = [
              config.systemd.package
              pkgs.coreutils
              pkgs.curl
              pkgs.findutils
              pkgs.gnused
              pkgs.jq
              pkgs.util-linux
              fallbackEntry
            ]
            ++ lib.optional (cfg.comin != null) cfg.comin;
            runtimeEnv = {
              inherit ATTEMPTED BOOT INSTALLED;
              HAS_COMIN = cfg.comin != null;
              REQUIRED_URLS = cfg.requiredUrls;
              WAIT_MINUTES = cfg.waitMinutes;
            };
            text = builtins.readFile ./auto-reboot.bash;
          }
        );
      };
    };

    # This isn't a check, but NixOS runs nothing else between comin's cleanup and
    # installing the boot entries. A failure shouldn't stop the deployment:
    # auto-reboot won't reboot without a generation to go back to.
    system.preSwitchChecks.link-last-working = ''
      if [[ $2 == switch || $2 == boot ]]; then
        ${lib.getExe linkLastWorking} || echo "warning: couldn't keep the last generation that worked" >&2
      fi
    '';

    boot.loader.systemd-boot = {
      bootCounting = {
        enable = true;
        inherit (cfg) tries;
      };
      # Otherwise, systemd-boot goes back to the generation with the highest
      # number. That may never have been booted, or be an old one: comin
      # numbers its generations separately from `nixos-rebuild`.
      extraInstallCommands = ''
        ${lib.getExe setFallbackEntry} || echo "warning: couldn't set the generation to go back to" >&2
      '';
    };

    # When the initrd fails, panic. After any panic, restart in 10 seconds.
    boot.kernelParams = [
      "boot.panic_on_fail"
      "panic=10"
    ];
    # After the initrd, keep going without whatever failed, since SSH may still
    # work. If it doesn't, boot-health restarts.
    systemd.enableEmergencyMode = false;

    # systemd marks the generation as good after boot-complete.target, which
    # gives it unlimited tries
    systemd.services.systemd-bless-boot.unitConfig.ConditionPathExists = "!${UNPROVEN}";
    systemd.services.boot-health = {
      description = "Check that this generation works";
      requiredBy = [ "boot-complete.target" ];
      before = [ "boot-complete.target" ];
      restartIfChanged = false;
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        TimeoutStartSec = "infinity";
        ExecStart = lib.getExe (
          pkgs.writeShellApplication {
            name = "boot-health";
            runtimeInputs = [
              config.systemd.package
              pkgs.coreutils
              pkgs.curl
              config.nix.package
              fallbackEntry
            ];
            runtimeEnv = {
              inherit ATTEMPTED LAST_WORKING UNPROVEN;
              BLESS_BOOT = "${config.systemd.package}/lib/systemd/systemd-bless-boot";
              HEALTH_URLS = cfg.healthUrls;
              HEALTH_MINUTES = cfg.healthMinutes;
              SSH_PORT = lib.head config.services.openssh.ports;
            };
            text = builtins.readFile ./boot-health.bash;
          }
        );
      };
    };

    assertions = [
      {
        assertion = config.boot.loader.systemd-boot.enable;
        message = "core.auto-reboot needs systemd-boot, to go back to the last generation that worked.";
      }
      {
        assertion = config.services.openssh.enable;
        message = "core.auto-reboot needs an SSH server, since a generation only counts as working once SSH does.";
      }
    ];
  };
}
