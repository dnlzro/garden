{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    The Ghostty terminal, with its config symlinked from ./config.ghostty.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    # Named in ./config.ghostty
    includes = with den.aspects; [
      fonts.cultivar
      fonts.nerd-symbols
    ];

    homeManager = { config, pkgs, ... }: {
      programs.ghostty = {
        enable = true;
        # nixpkgs only builds Ghostty from source on Linux; macOS gets the
        # upstream binary
        package = if pkgs.stdenv.hostPlatform.isDarwin then pkgs.ghostty-bin else pkgs.ghostty;
        enableFishIntegration = config.programs.fish.enable;
      };

      xdg.configFile."ghostty/config.ghostty" = config.lib.file.mkSymlink ./config.ghostty;
    };
  };
}
