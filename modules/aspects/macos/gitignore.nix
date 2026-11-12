{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager = {
      programs.git.ignores = [
        ".DS_Store"
        "._*"
      ];
    };
  };
}
