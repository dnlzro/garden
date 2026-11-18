{
  aspectPath,
  den,
  lib,
  ...
}:
let
  tapToClick = {
    name = "tap-to-click";
    homeManager.targets.darwin = {
      defaults."com.apple.AppleMultitouchTrackpad".Clicking = true;
      currentHostDefaults.NSGlobalDomain."com.apple.mouse.tapBehavior" = 1;
    };
  };

  noForceClick = {
    name = "no-force-click";
    homeManager.targets.darwin.defaults = {
      "com.apple.AppleMultitouchTrackpad".ForceSuppressed = true;
      NSGlobalDomain."com.apple.trackpad.forceClick" = false;
    };
  };

  silentClicking = {
    name = "silent-clicking";
    homeManager.targets.darwin.defaults."com.apple.AppleMultitouchTrackpad".ActuationStrength = 0;
  };
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    includes = [
      den.aspects.macos.defaults.apply
      tapToClick
      noForceClick
      silentClicking
    ];
  };
}
