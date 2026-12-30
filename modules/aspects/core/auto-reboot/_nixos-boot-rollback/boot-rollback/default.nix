{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;
  cfg = config.services.boot-rollback;

  # Not in system-profiles, where some deployment tools (e.g., comin) delete the
  # profiles they don't know
  LAST_WORKING = "/nix/var/nix/profiles/last-working";
  INSTALLED = "/run/boot-entries-installed";
  UNPROVEN = "/run/booted-system-unproven";
  BOOT = config.boot.loader.efi.efiSysMountPoint;

  nextEntry = pkgs.writeShellApplication {
    name = "next-entry";
    runtimeInputs = [ pkgs.gnused ];
    runtimeEnv = { inherit BOOT; };
    text = builtins.readFile ./next-entry.bash;
  };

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

  bootHealth = pkgs.writeShellApplication {
    name = "boot-health";
    runtimeInputs = [
      config.systemd.package
      pkgs.coreutils
      pkgs.curl
      config.nix.package
      fallbackEntry
    ];
    runtimeEnv = {
      inherit LAST_WORKING UNPROVEN;
      BLESS_BOOT = "${config.systemd.package}/lib/systemd/systemd-bless-boot";
      HEALTH_URLS = cfg.healthUrls;
      HEALTH_SECONDS = cfg.healthSeconds;
      SSH_PORT = lib.head config.services.openssh.ports;
    };
    text = builtins.readFile ./boot-health.bash;
  };
in
{
  options.services.boot-rollback = {
    enable = mkOption {
      type = types.bool;
      default = false;
      description = ''
        Whether to go back to the last generation that worked when a new one
        doesn't, however the host was rebooted. Needs systemd-boot and an SSH
        server.

        A new generation works once SSH and one of `healthUrls` respond. If they
        don't within `healthSeconds`, the host restarts. After `tries` failed
        boots, it goes back.
      '';
    };
    healthUrls = mkOption {
      type = types.listOf types.str;
      default = [
        "https://cache.nixos.org/nix-cache-info"
        "https://github.com"
      ];
      description = "A new generation must reach one of these to count as working.";
    };
    healthSeconds = mkOption {
      type = types.ints.positive;
      default = 5 * 60;
      description = "How long a new generation has to start working.";
    };
    tries = mkOption {
      type = types.ints.positive;
      default = 2;
      description = "How many times to try booting a new generation.";
    };

    internals = mkOption {
      type = types.attrsOf types.raw;
      internal = true;
      readOnly = true;
      description = "What `services.auto-reboot` uses from this module.";
    };
  };

  config = lib.mkMerge [
    {
      services.boot-rollback.internals = {
        inherit
          INSTALLED
          LAST_WORKING
          fallbackEntry
          nextEntry
          ;
      };
    }

    (lib.mkIf cfg.enable {
      # This isn't a check, but NixOS runs nothing else between a deployment
      # tool cleaning up its profiles and installing the boot entries. A failure
      # shouldn't stop the deployment.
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
        # number. That may never have been booted, or be an old one: each
        # profile numbers its generations separately.
        extraInstallCommands = ''
          ${lib.getExe setFallbackEntry} || echo "warning: couldn't set the generation to go back to" >&2
        '';
      };

      # When the initrd fails, panic. After any panic, restart in 10 seconds.
      boot.kernelParams = [
        "boot.panic_on_fail"
        "panic=10"
      ];
      # After the initrd, keep going without whatever failed, since SSH may
      # still work. If it doesn't, boot-health restarts.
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
          ExecStart = lib.getExe bootHealth;
        };
      };

      assertions = [
        {
          assertion = config.boot.loader.systemd-boot.enable;
          message = "services.boot-rollback needs systemd-boot, to go back to the last generation that worked.";
        }
        {
          assertion = config.services.openssh.enable;
          message = "services.boot-rollback needs an SSH server, since a generation only counts as working once SSH does.";
        }
      ];
    })
  ];
}
