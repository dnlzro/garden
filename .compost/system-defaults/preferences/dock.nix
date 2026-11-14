{
  # NOTE: Pinned apps (`persistent-apps`) are set by `den.batteries.dock-apps`
  den.aspects.darwin.system-defaults.preferences.dock = {
    homeManager = {
      targets.darwin.defaults."com.apple.dock" = {
        # Don't show files/folders/stacks
        persistent-others = [ ];
        # Don't show recent apps
        show-recents = false;
        # Disable resizing
        size-immutable = true;
        # Icon size
        tilesize = 40;
        # Minimize windows to dock using scale animation
        mineffect = "scale";

        # Autohide, with no delay and quicker show/hide animation
        autohide = true;
        autohide-delay = 0;
        autohide-time-modifier = 0.5;
      };
    };
  };
}
