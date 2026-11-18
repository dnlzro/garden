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
      targets.darwin.defaults.NSGlobalDomain = {
        # Switch between light and dark mode automatically
        AppleInterfaceStyleSwitchesAutomatically = true;
        # Grey theme colour
        AppleAccentColor = -1;
        AppleAquaColorVariant = 6;
        # Tinted + automatic icon and widget style
        AppleIconAppearanceTheme = "TintedAutomatic";
        # Small sidebar icon size
        NSTableViewDefaultSizeMode = 1;
        # Don't tint window background with wallpaper colour
        AppleReduceDesktopTinting = true;
        # Show scrollbars when scrolling
        AppleShowScrollBars = "WhenScrolling";
        # Click in the scrollbar to jump to the spot that's clicked
        AppleScrollerPagingBehavior = 1;
      };
    };
  };
}
