{
  den,
  ...
}:
{
  den.aspects.macos.defaults.menubar = {
    description = ''
      The menu bar: hidden until you need it, without the Spotlight or input
      menu icons.
    '';

    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin = {
      targets.darwin.defaults = {
        NSGlobalDomain = {
          # Auto-hide menu bar
          AppleMenuBarVisibleInFullscreen = false;
          _HIHideMenuBar = true;
        };
        # Hide Spotlight icon
        "com.apple.campo"."NSStatusItem VisibleCC Item-0" = false;
        "com.apple.TextInputMenu".visible = false;
        "com.apple.TextInputMenuAgent"."NSStatusItem VisibleCC Item-0" = false;
      };
    };
  };
}
