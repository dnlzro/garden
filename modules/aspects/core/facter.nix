{ aspectPath, lib, ... }:
let
  description = ''
    Hardware detection on NixOS, from the host's nixos-facter report (see
    `host.facterReport`). `install-host` writes the report when it installs
    the host; until then, there's nothing to load.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = [
      (
        { host, ... }:
        {
          nixos.hardware.facter.reportPath = lib.mkIf (builtins.pathExists host.facterReport) host.facterReport;
        }
      )
    ];
  };
}
