{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    Den's hostname battery, plus:

    1. A pretty name (with capitals and whitespace)
    2. On NixOS, a hostId derived from the hostname
  '';

  toPrettyName =
    str:
    let
      separators = [
        "-"
        "_"
      ];
      specialCases = {
        os = "OS";
        vm = "VM";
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
  # NixOS's ZFS module needs a stable `networking.hostId`
  #
  # NOTE: Renaming a host changes its hostId, so its ZFS pools refuse to import
  # until forced once (boot with `zfs_force=1`, or `zpool import -f`). The
  # exception is a root pool with `boot.zfs.forceImportRoot` on. To avoid that,
  # set `networking.hostId` to the old value in the host before renaming.
  setHostId = { host, ... }: {
    nixos.networking.hostId = lib.mkDefault (
      builtins.substring 0 8 (builtins.hashString "md5" host.hostName)
    );
  };
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = [
      den.batteries.hostname
      setPrettyName
      setHostId
    ];
  };
}
