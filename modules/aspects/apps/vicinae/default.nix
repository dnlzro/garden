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
        inherit (config.lib.file) mkSymlink mkPrivateSymlink;
      in
      {
        imports = [ inputs.vicinae.homeManagerModules.default ];

        programs.vicinae = {
          enable = true;
          launchd.enable = true;
        };

        xdg.configFile."vicinae/settings.json" = mkSymlink ./settings.jsonc;
        xdg.dataFile."vicinae/scripts" = mkSymlink ./scripts;

        # Snippets include personal info, so they're private
        xdg.dataFile."vicinae/snippets/snippets.json" = mkPrivateSymlink ./snippets.json;
      };
  };
}
