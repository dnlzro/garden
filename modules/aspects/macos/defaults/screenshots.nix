{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    Screenshots: copied to the clipboard instead of saved, without window
    shadows.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin = {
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
