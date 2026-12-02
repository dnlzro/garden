{ aspectPath, lib, ... }:
{
  den.aspects = lib.setAttrByPath aspectPath {
    homeDarwin = {
      home.file.".hushlogin".text = "";
    };
  };
}
