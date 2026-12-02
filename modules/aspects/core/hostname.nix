# Den's hostname battery, plus a pretty name and a NixOS hostId
{
  aspectPath,
  den,
  lib,
  ...
}:
let
  # Set "pretty name" from hostname; see:
  # - https://support.apple.com/en-ca/guide/mac-help/mchlp2322/mac
  # - https://man7.org/linux/man-pages/man5/machine-info.5.html
  toPrettyName =
    str:
    let
      separators = [
        "-"
        "_"
      ];
      specialCases = {
        # Generic
        os = "OS";
        vm = "VM";
        # Specific
        macos = "macOS";
        nixos = "NixOS";
      };
      parts = lib.strings.splitStringBy (prev: curr: builtins.elem curr separators) false str;
      toSentenceCase = part: specialCases.${part} or lib.toSentenceCase part;
    in
    lib.concatStringsSep " " (map toSentenceCase parts);
  setPrettyName =
    { host, ... }:
    let
      prettyName = toPrettyName host.hostName;
    in
    {
      darwin.networking.computerName = prettyName;
      nixos.environment.etc."machine-info".text = lib.mkAfter ''
        PRETTY_HOSTNAME="${prettyName}"
      '';
    };
  # Derive hostid from hostname (a stable /etc/hostid is required to use ZFS)
  setHostId = { host, ... }: {
    nixos.networking.hostId = builtins.substring 0 8 (builtins.hashString "md5" host.hostName);
  };
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    includes = [
      den.batteries.hostname
      setPrettyName
      setHostId
    ];
  };
}
