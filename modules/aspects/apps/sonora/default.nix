{
  den,
  lib,
  ...
}:
{
  den.aspects.apps.sonora = {
    description = ''
      Sonora, a music streaming app. Its settings are linked in place, so you
      can edit them without a rebuild, and it brings the font they name.
    '';

    includes = with den.aspects; [
      # Font is named in ./settings.toml
      fonts.unifora
    ];

    homeManager =
      {
        config,
        pkgs,
        self',
        ...
      }:
      let
        inherit (pkgs.stdenv.hostPlatform) isDarwin;
        settings = config.lib.file.mkSymlink ./settings.toml;
      in
      {
        home.packages = [ self'.packages.sonora-bin ];

        home.file."Library/Application Support/sonora/settings.toml" = lib.mkIf isDarwin settings;
        xdg.configFile."sonora/settings.toml" = lib.mkIf (!isDarwin) settings;
      };
  };
}
