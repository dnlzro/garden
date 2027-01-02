{ lib, ... }:
let
  gib = 1024 * 1024 * 1024;

  gc = {
    hour = 4;
    minute = 30;
  };
  optimise = {
    hour = 5;
    minute = 0;
  };

  pad = lib.fixedWidthNumber 2;
  systemdTime = { hour, minute }: "${pad hour}:${pad minute}";
  launchdTime =
    { hour, minute }:
    [
      {
        Hour = hour;
        Minute = minute;
      }
    ];
in
{
  den.aspects.core.nix = {
    description = ''
      Turns on flakes, and adds numtide's cache (`https://cache.numtide.com`)
      as a substituter, so packages from llm-agents don't have to be built.

      Every night, Nix deletes generations older than 30 days at 04:30, then
      deduplicates the store at 05:00. You can't roll back to anything older.
      During builds, Nix frees space up to 6 GiB whenever free space drops
      below 3 GiB, and on NixOS the daemon runs at low CPU and I/O priority.
    '';

    os = {
      nix = {
        settings = {
          experimental-features = [
            "nix-command"
            "flakes"
          ];

          substituters = [ "https://cache.numtide.com" ];
          trusted-public-keys = [
            "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
          ];

          # Keep headroom so builds don't fill the disk
          min-free = lib.mkDefault (3 * gib);
          max-free = lib.mkDefault (6 * gib);
        };

        gc = {
          automatic = true;
          options = "--delete-older-than 30d";
        };

        optimise.automatic = true;
      };
    };

    nixos = {
      nix = {
        gc.dates = systemdTime gc;
        optimise.dates = [ (systemdTime optimise) ];

        # Keep background Nix builds from hitching the desktop or services
        daemonCPUSchedPolicy = "batch";
        daemonIOSchedClass = "idle";
      };

      # Match `nix-optimise.service` so missed overnight GC runs don't fire on
      # battery at full priority when a laptop wakes up
      systemd.services.nix-gc = {
        unitConfig.ConditionACPower = true;
        serviceConfig = {
          CPUSchedulingPolicy = "idle";
          IOSchedulingClass = "idle";
          Nice = 19;
        };
      };
    };

    darwin.nix = {
      gc.interval = launchdTime gc;
      optimise.interval = launchdTime optimise;
    };
  };
}
