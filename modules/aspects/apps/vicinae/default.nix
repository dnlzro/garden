{
  aspectPath,
  den,
  lib,
  ...
}:
{
  den.aspects = lib.setAttrByPath aspectPath {
    # Font is named in ./settings.jsonc
    includes = [ den.aspects.fonts.unifora ];

    homeManager =
      {
        config,
        self',
        ...
      }:
      let
        inherit (config.lib.file) mkSymlink mkPrivateSymlink;
        package = self'.packages.vicinae-bin;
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

        xdg.configFile."vicinae/settings.json" = mkSymlink ./settings.jsonc;
        xdg.dataFile."vicinae/scripts" = mkSymlink ./scripts;

        xdg.dataFile."vicinae/snippets/snippets.json" = mkPrivateSymlink ./snippets.json;
      };
  };
}
