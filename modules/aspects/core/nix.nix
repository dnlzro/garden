{ aspectPath, lib, ... }:
let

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
  den.aspects = lib.setAttrByPath aspectPath {
    description = ''
      Turns on flakes, and lets any user add numtide's cache
      (`https://cache.numtide.com`) as a substituter. Nix doesn't use the cache
      unless you or a flake's `nixConfig` adds it.

      Every night, Nix deletes generations older than 30 days at 04:30, then
      deduplicates the store at 05:00. You can't roll back to anything older.
    '';

    os = {
      nix = {
        settings = {
          experimental-features = [
            "nix-command"
            "flakes"
          ];

          trusted-substituters = [ "https://cache.numtide.com" ];
          trusted-public-keys = [
            "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
          ];
        };

        gc = {
          automatic = true;
          options = "--delete-older-than 30d";
        };

        optimise.automatic = true;
      };
    };

    nixos.nix = {
      gc.dates = systemdTime gc;
      optimise.dates = [ (systemdTime optimise) ];
    };

    darwin.nix = {
      gc.interval = launchdTime gc;
      optimise.interval = launchdTime optimise;
    };
  };
}
