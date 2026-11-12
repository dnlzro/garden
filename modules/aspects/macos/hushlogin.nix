{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager = {
      home.file.".hushlogin".text = "";
    };
  };
}
