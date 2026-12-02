{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    Appearance: automatic light and dark mode, a grey accent colour, tinted icons,
    small sidebar icons, no wallpaper tinting, and scrollbars only while
    scrolling.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin = {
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
