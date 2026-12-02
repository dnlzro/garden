{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    Windows: no edge tiling or desktop reveal on wallpaper click, new documents
    saved locally rather than to iCloud, and save dialogs opened expanded.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin = {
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
