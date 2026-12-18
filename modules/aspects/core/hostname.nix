{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    Den's hostname battery, plus:

    1. A pretty name, with capitals and spaces (e.g., `rose-linux` becomes
       "Rose Linux"): the computer name on nix-darwin, and `PRETTY_HOSTNAME`
       on NixOS
    2. On NixOS, a `networking.hostId` derived from the hostname

    NOTE: Renaming a NixOS host changes its hostId, so its ZFS pools refuse to
    import until forced once (boot with `zfs_force=1`, or `zpool import -f`).
    The exception is a root pool with `boot.zfs.forceImportRoot` on. To avoid
    that, set `networking.hostId` to the old value in the host before renaming.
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
