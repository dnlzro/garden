{ aspectPath, lib, ... }:
let
  description = ''
    Nix settings for every host: flakes, automatic garbage collection (anything
    older than 30 days, nightly at 04:30), and store optimization (at 05:00).
  '';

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
    inherit description;

    os = {
      nix = {
        settings = {
          experimental-features = [
            "nix-command"
            "flakes"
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
