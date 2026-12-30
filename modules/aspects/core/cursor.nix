{ den, ... }:
{
  den.aspects.core.cursor = {
    description = ''
      The macOS mouse cursor on Linux, at about the size it is on a Mac.
    '';

    includes = [ (den.batteries.unfree [ "apple_cursor" ]) ];

    homeManager = { pkgs, ... }: {
      home.pointerCursor = {
        enable = true;
        package = pkgs.apple-cursor;
        name = "macOS";
        size = 24;
        gtk.enable = true;
        dotIcons.enable = false;
      };
    };
  };
}
