{
  den,
  ...
}:
{
  den.aspects.macos.defaults.privacy = {
    description = ''
      Turns off Apple's personalized ads.
    '';

    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin = {
      targets.darwin.defaults."com.apple.AdLib".allowApplePersonalizedAdvertising = false;
    };
  };
}
