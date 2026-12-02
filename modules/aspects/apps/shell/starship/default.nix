{ aspectPath, lib, ... }:
let
  description = ''
    The Starship prompt, with a transient prompt, and its config symlinked from
    ./starship.toml.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeManager =
      { config, ... }:
      {
        programs.starship = {
          enable = true;
          enableTransience = true;
          enableFishIntegration = config.programs.fish.enable;
        };

        xdg.configFile."starship.toml" = config.lib.file.mkSymlink ./starship.toml;
      };
  };
}
