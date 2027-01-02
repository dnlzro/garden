{ den, ... }:
{
  den.aspects.apps.mpv = {
    description = ''
      mpv, a video and audio player, with the ModernZ on-screen controls and
      thumbfast for seek-bar previews.
    '';

    homeManager =
      { pkgs, ... }:
      {
        programs.mpv = {
          enable = true;
          scripts = with pkgs.mpvScripts; [
            modernz
            thumbfast
          ];
          config = {
            # ModernZ replaces the built-in controls and seek bar
            osc = false;
            osd-bar = false;
            border = false;
            # Stay open when a video finishes, like IINA
            keep-open = true;
          };
          scriptOpts.modernz = {
            # Matches `core.window-buttons`: the window manager handles closing
            # and resizing
            window_controls = false;
            vidscale = false;
          };
        };
      };
  };
}
