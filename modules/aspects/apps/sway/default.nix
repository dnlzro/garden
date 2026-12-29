{ den, ... }:
{
  den.aspects.apps.sway = {
    description = ''
      Sway, a tiling Wayland compositor for NixOS. Its config is linked in
      place so you can edit it without a rebuild. It brings the cursor
      its config names.
    '';

    # The cursor is named in ./config
    includes = [ den.aspects.core.cursor ];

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
