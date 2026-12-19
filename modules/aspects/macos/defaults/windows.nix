{
  den,
  ...
}:
{
  den.aspects.macos.defaults.windows = {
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
