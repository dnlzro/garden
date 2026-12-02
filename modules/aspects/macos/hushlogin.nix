{ aspectPath, lib, ... }:
let
  description = ''
    Hide the "Last login" message in new terminal sessions.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    homeDarwin = {
      home.file.".hushlogin".text = "";
    };
  };
}
