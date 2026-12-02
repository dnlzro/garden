{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      { config, self', ... }:
      let
        package = self'.packages.rift-bin;
      in
      {
        home.packages = [ package ];

        # Rift hot-reloads this on save
        xdg.configFile."rift/config.toml" = config.lib.file.mkSymlink ./config.toml;

        # Same job as `rift service install`, but managed by Home Manager so
        # the plist points at the current store path
        launchd.agents.rift = {
          enable = true;
          config = {
            ProgramArguments = [ "${package}/bin/rift" ];
            RunAtLoad = true;
            KeepAlive = {
              Crashed = true;
              SuccessfulExit = false;
            };
            ProcessType = "Interactive";
          };
        };
      };
  };
}
