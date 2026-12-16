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
      targets.darwin.defaults."com.apple.screencapture" = {
        # Clipboard history keeps screenshots, so there's no need to save files
        target-screenshot = "clipboard";
        disable-shadow = true;
      };
    };
  };
}
