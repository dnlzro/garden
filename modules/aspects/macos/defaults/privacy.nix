{
  den,
  ...
}:
{
  den.aspects.macos.defaults.privacy = {
    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin = {
      targets.darwin.defaults."com.apple.AdLib".allowApplePersonalizedAdvertising = false;
    };
  };
}
