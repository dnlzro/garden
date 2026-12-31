{
  den.aspects.core.window-buttons = {
    description = ''
      Hides the close, minimize, and maximize buttons in window title bars on
      Linux, since the window manager has key bindings for them. It covers GTK
      and Electron apps that follow GNOME's button layout, but not apps that
      draw their own buttons.
    '';

    nixos.programs.dconf.enable = true;

    # Nothing on either side of the colon
    homeManager.dconf.settings."org/gnome/desktop/wm/preferences".button-layout = ":";
  };
}
