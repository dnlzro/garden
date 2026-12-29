{ den, ... }:
{
  den.aspects.fonts.system-ui = {
    description = ''
      The default fonts on Linux: Unifora in GTK apps, and wherever an app or
      website asks for `system-ui` or `sans-serif`, and Cultivar for
      `monospace`.
    '';

    includes = with den.aspects; [
      fonts.cultivar
      fonts.unifora
    ];

    homeManager = {
      gtk = {
        enable = true;
        gtk2.enable = false;
        font = {
          name = "Unifora";
          size = 11;
        };
      };

      fonts.fontconfig = {
        enable = true;
        defaultFonts = {
          sansSerif = [ "Unifora" ];
          monospace = [ "Cultivar" ];
        };
        configFile.system-ui = {
          enable = true;
          # Before the system's own preferences (52 and up)
          priority = 50;
          settings = {
            description = "Use Unifora as the system UI font";
            # The Retalic (back-slanted) styles don't declare a slant, so
            # fontconfig picks them over the upright ones
            selectfont.rejectfont.glob = "*/unifora-*retalic.otf";
            alias = {
              "@binding" = "same";
              family = "system-ui";
              prefer.family = "Unifora";
            };
          };
        };
      };
    };
  };
}
