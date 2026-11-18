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
      targets.darwin.defaults = {
        "com.apple.WindowManager" = {
          # Don't reveal the desktop on wallpaper click
          EnableStandardClickToShowDesktop = false;
          # Don't tile windows when dragged to a screen edge, and no gaps
          # between tiled windows
          EnableTilingByEdgeDrag = false;
          EnableTiledWindowMargins = false;
        };

        NSGlobalDomain = {
          # Save new documents to disk, not iCloud
          NSDocumentSaveNewDocumentsToCloud = false;
          # Open save dialogs expanded
          NSNavPanelExpandedStateForSaveMode = true;
          NSNavPanelExpandedStateForSaveMode2 = true;
        };
      };
    };
  };
}
