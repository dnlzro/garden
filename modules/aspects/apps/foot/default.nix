{
  den,
  ...
}:
{
  den.aspects.apps.foot = {
    description = ''
      Foot, a lightweight Wayland terminal, running in server mode so new
      `footclient` windows open almost instantly. Its config is linked in place
      so you can edit it without a rebuild, and it brings the fonts its config
      names.
    '';

    # Fonts are named in ./foot.ini
    includes = with den.aspects; [
      fonts.cultivar
      fonts.nerd-symbols
    ];

    homeManager =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      {
        programs.foot = {
          enable = true;
          server.enable = true;
        };

        xdg.configFile."foot/foot.ini" = config.lib.file.mkSymlink ./foot.ini;

        # Start in the system's current mode. After that, the core.dark-mode aspect
        # tells Foot when to switch.
        systemd.user.services.foot.Service.ExecStart = lib.mkForce (
          pkgs.writeShellScript "foot-server" ''
            theme=light
            if [[ "$(${lib.getExe pkgs.dconf} read /org/gnome/desktop/interface/color-scheme)" == *prefer-dark* ]]; then
              theme=dark
            fi
            exec ${lib.getExe config.programs.foot.package} --server --override=initial-color-theme="$theme"
          ''
        );
      };
  };
}
