{
  den,
  ...
}:
{
  den.aspects.macos.defaults.finder = {
    description = ''
      Finder: every file extension shown, list view, folders first, searches in
      the current folder, and the path bar. It also stops leaving `.DS_Store`
      files on network and USB drives.
    '';

    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin = {
      targets.darwin.defaults = {
        NSGlobalDomain.AppleShowAllExtensions = true;

        "com.apple.finder" = {
          FXEnableExtensionChangeWarning = false;
          # List view
          FXPreferredViewStyle = "Nlsv";
          # Keep folders on top when sorting by name
          _FXSortFoldersFirst = true;
          # Search the current folder by default
          FXDefaultSearchScope = "SCcf";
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
