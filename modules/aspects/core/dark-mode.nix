{ den, ... }:
{
  den.aspects.core.dark-mode = {
    description = ''
      System-wide dark and light mode on Linux. darkman switches at sunrise and
      sunset in Toronto, wherever the machine is. It sets the GNOME colour
      scheme that the desktop portal reports, which GTK apps, Zen, and
      Niri's bar follow, and signals Foot to switch themes.
    '';

    nixos.programs.dconf.enable = true;

    homeManager =
      { lib, pkgs, ... }:
      {
        services.darkman = {
          enable = true;
          # Toronto. Fixed coordinates save running a location service.
          settings = {
            lat = 43.65;
            lng = -79.38;
            usegeoclue = false;
          };
          scripts.color-scheme = ''
            case "$1" in
              dark)
                scheme=prefer-dark
                signal=USR1
                ;;
              *)
                scheme=prefer-light
                signal=USR2
                ;;
            esac
            ${lib.getExe pkgs.dconf} write /org/gnome/desktop/interface/color-scheme "'$scheme'"
            ${pkgs.procps}/bin/pkill -"$signal" -x foot || true
          '';
        };
      };
  };
}
