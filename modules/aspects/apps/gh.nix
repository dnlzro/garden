{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager = {
      programs.gh = {
        enable = true;
      };
    };
  };
}
