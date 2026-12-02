{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    The menu bar: auto-hidden, without the Spotlight or input menu icons.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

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
        # Hide input menu
        "com.apple.TextInputMenu".visible = false;
        "com.apple.TextInputMenuAgent"."NSStatusItem VisibleCC Item-0" = false;
      };
    };
  };
}
