{
  den.aspects.macos.startup-chime = {
    description = ''
      Turns off the chime a Mac plays when it starts up. The setting is stored
      in the Mac's firmware, so it covers other systems on the same Mac too.
    '';

    darwin.system.startup.chime = false;
  };
}
