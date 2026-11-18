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
