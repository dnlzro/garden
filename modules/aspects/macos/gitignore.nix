{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeDarwin = {
      programs.git.ignores = [
        ".DS_Store"
        "._*"
      ];
    };
  };
}
