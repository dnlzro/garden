{
  den,
  ...
}:
{
  den.aspects.apps.ghostty = {
    description = ''
      Ghostty, a terminal, with its config linked in place so you can edit it
      without a rebuild. It brings the fonts its config names. On Linux, it
      starts in the background at sign-in, so new windows open almost instantly,
      and it follows the system's dark and light mode.
    '';

    # Fonts are named in ./config.ghostty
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
      let
        inherit (config.lib.file) mkSymlink;
        unit = "systemd/user/app-com.mitchellh.ghostty.service";
      in
      {
        programs.ghostty = {
          enable = true;
          # nixpkgs only builds Ghostty from source on Linux; macOS gets the
          # upstream binary
          package = if pkgs.stdenv.hostPlatform.isDarwin then pkgs.ghostty-bin else pkgs.ghostty;
          enableFishIntegration = config.programs.fish.enable;
        };

        xdg.configFile = lib.mkMerge [
          { "ghostty/config.ghostty" = mkSymlink ./config.ghostty; }

          (lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
            "ghostty/linux.ghostty" = mkSymlink ./linux.ghostty;
            "ghostty/themes" = mkSymlink ./themes;

            # Home Manager installs Ghostty's service, but doesn't enable it, so
            # it would only start with the first window
            "systemd/user/graphical-session.target.wants/app-com.mitchellh.ghostty.service".source =
              config.xdg.configFile.${unit}.source;
          })
        ];
      };
  };
}
