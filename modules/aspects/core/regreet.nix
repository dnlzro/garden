{ den, lib, ... }:
{
  den.aspects.core.regreet = {
    description = ''
      ReGreet, a graphical login greeter on NixOS, run by greetd inside a
      minimal Sway. It remembers the last user and session, and uses the same
      cursor and system UI font as the desktop.
    '';

    includes = with den.aspects; [
      core.cursor
      fonts.system-ui
    ];

    # The last user and session, and the font and shader caches
    cache = "/var/lib/regreet";

    nixos =
      { config, pkgs, ... }:
      let
        cfg = config.services.displayManager.regreet;
        cursorSize = 24;

        # The UI font is only installed for Home Manager users, so give the
        # greeter their font config
        fontconfig = pkgs.writeText "regreet-fonts.conf" ''
          <?xml version="1.0"?>
          <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
          <fontconfig>
            <include>/etc/fonts/fonts.conf</include>
            ${lib.concatMapStringsSep "\n  " (
              user: ''<include ignore_missing="yes">${user.home-files}/.config/fontconfig/conf.d</include>''
            ) (lib.attrValues config.home-manager.users)}
          </fontconfig>
        '';

        # The only key binding is the power button, so there's nothing to open
        # from the login screen
        swayConfig = pkgs.writeText "regreet-sway-config" ''
          xwayland disable
          default_border none
          output eDP-1 scale 1.7166667
          output * bg #1e1e1e solid_color
          seat * xcursor_theme ${cfg.cursorTheme.name} ${toString cursorSize}

          input type:touchpad {
              tap enabled
              natural_scroll enabled
              pointer_accel 0
          }

          bindsym XF86PowerOff exec ${config.systemd.package}/bin/systemctl suspend

          exec "${lib.getExe cfg.package}; ${config.programs.sway.package}/bin/swaymsg exit"
        '';

        # The console shows for a moment between the greeter and the desktop, so
        # keep it blank: hide the cursor, and send logs to the journal.
        #
        # GTK otherwise waits for desktop portals, which don't run here
        start = pkgs.writeShellScript "start-regreet" ''
          printf '\e[?25l\e[H\e[2J'
          export FONTCONFIG_FILE=${fontconfig}
          # The greeter's home is read-only, so fonts and shaders would
          # otherwise be processed again at every boot
          export XDG_CACHE_HOME=/var/lib/regreet/cache
          export GTK_USE_PORTAL=0 GDK_DEBUG=no-portals
          export XCURSOR_PATH=${cfg.cursorTheme.package}/share/icons
          export XDG_DATA_DIRS=${config.services.displayManager.sessionData.desktops}/share:${cfg.iconTheme.package}/share:$XDG_DATA_DIRS
          exec ${config.systemd.package}/bin/systemd-cat --identifier=regreet \
            ${pkgs.dbus}/bin/dbus-run-session ${lib.getExe config.programs.sway.package} --config ${swayConfig}
        '';
      in
      {
        services.displayManager.regreet = {
          enable = true;
          cursorTheme = {
            package = pkgs.apple-cursor;
            name = "macOS";
          };
          font = {
            name = "Unifora";
            size = 12;
          };
          settings.GTK.application_prefer_dark_theme = true;
        };

        # The greeter's Sway handles the power button
        services.logind.settings.Login.HandlePowerKey = "ignore";

        services.greetd.settings.default_session.command = "${start}";

        # NixOS uses `idle`, which waits up to 5 seconds for every other service
        # to finish starting, to keep boot messages off a text greeter
        systemd.services.greetd.serviceConfig.Type = lib.mkForce "simple";
      };
  };
}
