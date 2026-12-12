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
