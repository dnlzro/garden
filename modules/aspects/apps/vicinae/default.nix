{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      {
        config,
        inputs',
        pkgs,
        ...
      }:
      let
        inherit (config.lib.file) mkRelativeSymlink;
        package = pkgs.local.vicinae-bin;
      in
      {
        home.packages = [ package ];

        launchd.agents.vicinae = {
          enable = true;
          config = {
            ProgramArguments = [
              "${package}/Applications/Vicinae.app/Contents/MacOS/vicinae-cli"
              "server"
            ];
            RunAtLoad = true;
            KeepAlive = {
              Crashed = true;
              SuccessfulExit = false;
            };
            ProcessType = "Interactive";
          };
        };

        xdg.configFile."vicinae/settings.json" = mkRelativeSymlink ./settings.jsonc;
        xdg.dataFile."vicinae/scripts" = mkRelativeSymlink ./scripts;
      };
  };
}
