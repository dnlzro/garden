{
  den.aspects.darwin.system-defaults.preferences.menubar = {
    homeManager = {
      targets.darwin.defaults = {
        NSGlobalDomain = {
          # Auto-hide menu bar
          AppleMenuBarVisibleInFullscreen = false;
          _HIHideMenuBar = true;
        };
        # Hide Spotlight icon
        "com.apple.campo"."NSStatusItem VisibleCC Item-0" = false;
        # Hide input menu
        "com.apple.TextInputMenu".visible = false;
        "com.apple.TextInputMenuAgent"."NSStatusItem VisibleCC Item-0" = false;
      };
    };
  };
}
