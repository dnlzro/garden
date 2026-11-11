{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager = { config, pkgs, ... }: {
      programs.ghostty = {
        enable = true;
        package = pkgs.ghostty-bin;
        enableFishIntegration = config.programs.fish.enable;
      };

      xdg.configFile."ghostty/config.ghostty" = config.lib.file.mkRelativeSymlink ./config.ghostty;
    };
  };
}
