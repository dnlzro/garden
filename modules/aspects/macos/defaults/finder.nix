{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    Finder: list view, folders first, all file extensions shown, the path bar,
    searching the current folder, and no .DS_Store files on network or USB
    drives.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin = {
      targets.darwin.defaults = {
        # Always show file extensions
        NSGlobalDomain.AppleShowAllExtensions = true;

        "com.apple.finder" = {
          # Don't warn when changing a file extension
          FXEnableExtensionChangeWarning = false;
          # List view
          FXPreferredViewStyle = "Nlsv";
          # Keep folders on top when sorting by name
          _FXSortFoldersFirst = true;
          # Search the current folder by default
          FXDefaultSearchScope = "SCcf";
          # Show the path bar
          ShowPathbar = true;
        };

        # Don't write .DS_Store files to network or USB drives
        "com.apple.desktopservices" = {
          DSDontWriteNetworkStores = true;
          DSDontWriteUSBStores = true;
        };
      };
    };
  };
}
