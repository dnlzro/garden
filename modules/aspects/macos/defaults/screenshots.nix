{
  den,
  ...
}:
{
  den.aspects.macos.defaults.screenshots = {
    description = ''
      Screenshots go to the clipboard, not to files, and have no window
      shadow.
    '';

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
