{
  den,
  ...
}:
{
  den.aspects.macos.defaults.dock = {
    description = ''
      The Dock: hidden until you need it, with no recent apps, a fixed size,
      and Spaces kept in the order you put them.
    '';

    includes = [ den.aspects.macos.defaults.apply ];

    homeDarwin = {
      targets.darwin.defaults."com.apple.dock" = {
        # Don't show files/folders/stacks
        persistent-others = [ ];
        show-recents = false;
        size-immutable = true;
        tilesize = 44;
        mineffect = "scale";
        # Don't rearrange Spaces based on most recent use
        mru-spaces = false;

        autohide = true;
        autohide-delay = 0;
        autohide-time-modifier = 0.5;
      };
    };
  };
}
