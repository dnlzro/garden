{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    Privacy: no personalized ads from Apple.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin = {
      # Turn off personalized ads from Apple
      targets.darwin.defaults."com.apple.AdLib".allowApplePersonalizedAdvertising = false;
    };
  };
}
