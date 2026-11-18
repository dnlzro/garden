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
      targets.darwin.defaults."com.apple.screencapture" = {
        # Copy screenshots to the clipboard instead of saving a file (clipboard
        # history keeps them around if needed)
        target-screenshot = "clipboard";
        # No drop shadow on window screenshots
        disable-shadow = true;
      };
    };
  };
}
