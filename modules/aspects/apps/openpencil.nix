{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      { pkgs, ... }:
      let
        mcp = pkgs.local.openpencil-mcp;
      in
      {
        home.packages = [
          pkgs.local.openpencil-bin
          mcp
        ];

        programs.mcp = {
          enable = true;
          servers.open-pencil.command = lib.getExe mcp;
        };
      };
  };
}
