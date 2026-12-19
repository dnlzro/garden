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
      # Font is named in ./settings.json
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
        settings = config.lib.file.mkSymlink ./settings.json;
      in
      {
        home.packages = [ self'.packages.sonora-bin ];

        # TODO: Sonora's next release moves settings.json over to settings.toml
        # (with some keys renamed) on its first launch, then renames the link
        # out of the way. After that, link settings.toml instead.
        home.file."Library/Application Support/sonora/settings.json" = lib.mkIf isDarwin settings;
        xdg.configFile."sonora/settings.json" = lib.mkIf (!isDarwin) settings;
      };
  };
}
