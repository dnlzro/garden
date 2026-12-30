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
      { config, ... }:
      {
        programs.foot = {
          enable = true;
          server.enable = true;
        };

        xdg.configFile."foot/foot.ini" = config.lib.file.mkSymlink ./foot.ini;
      };
  };
}
