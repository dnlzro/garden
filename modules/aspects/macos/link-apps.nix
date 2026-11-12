# Symlink apps on Darwin instead of copying (to save space)
{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager = {
      targets.darwin = {
        copyApps.enable = false;
        linkApps.enable = true;
      };
    };
  };
}
