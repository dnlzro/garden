# TODO: Find a way to make this unnecessary (i.e., provide it to agents only)
{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager = {
      programs.gh = {
        enable = true;
      };
    };
  };
}
