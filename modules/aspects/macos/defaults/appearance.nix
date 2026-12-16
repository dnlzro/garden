{
  aspectPath,
  den,
  lib,
  ...
}:
{
  den.aspects = lib.setAttrByPath aspectPath {
    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin = {
      targets.darwin.defaults.NSGlobalDomain = {
        AppleInterfaceStyleSwitchesAutomatically = true;
        # Graphite accent and highlight colour
        AppleAccentColor = -1;
        AppleAquaColorVariant = 6;
        AppleIconAppearanceTheme = "TintedAutomatic";
        # Small sidebar icon size
        NSTableViewDefaultSizeMode = 1;
        # Don't tint window background with wallpaper colour
        AppleReduceDesktopTinting = true;
        AppleShowScrollBars = "WhenScrolling";
        # Click in the scrollbar to jump to the spot that's clicked
        AppleScrollerPagingBehavior = 1;
      };
    };
  };
}
