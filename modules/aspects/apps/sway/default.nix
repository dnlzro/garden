{ den, ... }:
{
  den.aspects.apps.sway = {
    description = ''
      Sway, a tiling Wayland compositor for NixOS. Its config is linked in
      place so you can edit it without a rebuild. It brings the cursor and font
      its config names.
    '';

    # The cursor and font are named in ./config
    includes = with den.aspects; [
      core.cursor
      fonts.system-ui
    ];

    nixos =
      { pkgs, ... }:
      {
        programs.sway = {
          enable = true;
          wrapperFeatures.gtk = true;
        };

        environment.systemPackages = with pkgs; [
          slurp
          wl-clipboard
        ];
      };

    homeManager =
      { config, ... }:
      {
        xdg.configFile."sway/config" = config.lib.file.mkSymlink ./config;
      };
  };
}
