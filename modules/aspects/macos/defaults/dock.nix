{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    The dock: auto-hidden with no delay, a fixed icon size, no recent apps, and
    Spaces kept in order. Pinned apps are set by macos.dock-apps.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin = {
      targets.darwin.defaults."com.apple.dock" = {
        # Don't show files/folders/stacks
        persistent-others = [ ];
        # Don't show recent apps
        show-recents = false;
        # Disable resizing
        size-immutable = true;
        # Icon size
        tilesize = 44;
        # Minimize windows to dock using scale animation
        mineffect = "scale";
        # Don't rearrange Spaces based on most recent use
        mru-spaces = false;

        # Autohide, with no delay and quicker show/hide animation
        autohide = true;
        autohide-delay = 0;
        autohide-time-modifier = 0.5;
      };
    };
  };
}
