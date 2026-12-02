{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    The trackpad: tap to click, no Force Click, and silent clicking.
  '';

  tapToClick = {
    name = "tap-to-click";
    homeDarwin.targets.darwin = {
      defaults."com.apple.AppleMultitouchTrackpad".Clicking = true;
      currentHostDefaults.NSGlobalDomain."com.apple.mouse.tapBehavior" = 1;
    };
  };

  noForceClick = {
    name = "no-force-click";
    homeDarwin.targets.darwin.defaults = {
      "com.apple.AppleMultitouchTrackpad".ForceSuppressed = true;
      NSGlobalDomain."com.apple.trackpad.forceClick" = false;
    };
  };

  silentClicking = {
    name = "silent-clicking";
    homeDarwin.targets.darwin.defaults."com.apple.AppleMultitouchTrackpad".ActuationStrength = 0;
  };
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = [
      den.aspects.macos.defaults.apply
      tapToClick
      noForceClick
      silentClicking
    ];
  };
}
