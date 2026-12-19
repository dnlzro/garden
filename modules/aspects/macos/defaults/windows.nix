{
  den,
  ...
}:
{
  den.aspects.macos.defaults.windows = {
    description = ''
      Windows: clicking the wallpaper doesn't hide them, dragging one to a
      screen edge doesn't tile it, and save dialogs open expanded, saving to the
      Mac instead of iCloud.
    '';

    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin = {
      targets.darwin.defaults = {
        "com.apple.WindowManager" = {
          # Clicking the wallpaper reveals the desktop only in Stage Manager
          EnableStandardClickToShowDesktop = false;
          EnableTilingByEdgeDrag = false;
          EnableTiledWindowMargins = false;
        };

        NSGlobalDomain = {
          NSDocumentSaveNewDocumentsToCloud = false;
          NSNavPanelExpandedStateForSaveMode = true;
          NSNavPanelExpandedStateForSaveMode2 = true;
        };
      };
    };
  };
}
