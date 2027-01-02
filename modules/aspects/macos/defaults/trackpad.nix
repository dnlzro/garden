{ den, ... }:
{
  den.aspects.macos.defaults.trackpad = {
    description = ''
      The trackpad: tap to click, no Force Click, and quieter clicks.
    '';

    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin.targets.darwin = {
      # Tap to click
      defaults."com.apple.AppleMultitouchTrackpad".Clicking = true;
      currentHostDefaults.NSGlobalDomain."com.apple.mouse.tapBehavior" = 1;

      # No Force Click
      defaults."com.apple.AppleMultitouchTrackpad".ForceSuppressed = true;
      defaults.NSGlobalDomain."com.apple.trackpad.forceClick" = false;

      # Quieter clicks
      defaults."com.apple.AppleMultitouchTrackpad".ActuationStrength = 0;
    };
  };
}
