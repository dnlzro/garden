{ den, ... }:
{
  den.aspects.apps.sway = {
    description = ''
      Sway, a tiling Wayland compositor for NixOS. Its config is linked in
      place so you can edit it without a rebuild.

      wob shows the volume and brightness in the middle of Sway's bar for a
      moment when you change them.
    '';

    includes = [ den.aspects.core.wayland-session ];

    nixos =
      { config, pkgs, ... }:
      {
        programs.sway = {
          enable = true;
          wrapperFeatures.gtk = true;

          # When started from the login screen or a console, log to the journal
          # so no text flashes on screen before Sway appears
          extraSessionCommands = ''
            if [[ "$(${pkgs.coreutils}/bin/readlink /proc/$$/fd/1)" == /dev/tty[0-9]* ]]; then
              exec ${config.systemd.package}/bin/systemd-cat --identifier=sway "$0" "$@"
            fi

            # NixOS doesn't pass this on to systemd, but Electron apps started
            # from there (e.g., by Vicinae) need it. Otherwise, they use X11,
            # which is blurry with fractional scaling.
            export XDG_SESSION_TYPE=wayland
            ${config.systemd.package}/bin/systemctl --user import-environment XDG_SESSION_TYPE || true
          '';
        };

        environment.systemPackages = [ pkgs.slurp ];
      };

    homeManager =
      { config, ... }:
      {
        xdg.configFile."sway/config" = config.lib.file.mkSymlink ./config;

        # With this on, Sway doesn't focus Vicinae when it opens (see
        # https://github.com/vicinaehq/vicinae/issues/1336)
        programs.vicinae.settings.close_on_focus_loss = false;

        # Blends into Sway's bottom bar (same #323232 colour and 24px height)
        services.wob = {
          enable = true;
          settings = {
            "" = {
              timeout = 1000;
              width = 240;
              height = 24;
              border_offset = 0;
              border_size = 0;
              bar_padding = 9;
              anchor = "bottom center";
              margin = 0;
              background_color = "323232ff";
              bar_color = "ffffffff";
              border_color = "323232ff";
            };
            "style.muted" = {
              background_color = "323232ff";
              bar_color = "707070ff";
              border_color = "323232ff";
            };
          };
        };
      };
  };
}
