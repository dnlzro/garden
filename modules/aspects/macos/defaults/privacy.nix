{
  aspectPath,
  den,
  lib,
  ...
}:
{
  den.aspects = lib.setAttrByPath aspectPath {
    includes = [ den.aspects.macos.defaults.apply ];

    homeManager = {
      # Turn off personalized ads from Apple
      targets.darwin.defaults."com.apple.AdLib".allowApplePersonalizedAdvertising = false;
    };
  };
}
