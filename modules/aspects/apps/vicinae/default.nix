{
  aspectPath,
  lib,
  inputs,
  ...
}:
{
  flake-file.inputs.vicinae.url = "github:dnlzro/vicinae/fix/preserve-symlinked-config";

  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      {
        config,
        ...
      }:
      let
        inherit (config.lib.file) mkRelativeSymlink;
      in
      {
        imports = [ inputs.vicinae.homeManagerModules.default ];

        programs.vicinae = {
          enable = true;
          launchd.enable = true;
        };

        xdg.configFile."vicinae/settings.json" = mkRelativeSymlink ./settings.jsonc;
        xdg.dataFile."vicinae/scripts" = mkRelativeSymlink ./scripts;
      };
  };
}
