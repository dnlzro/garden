# Define where each host's nixos-facter report lives. `install-host` writes it,
# and core.facter loads it.
{ lib, rootPath, ... }:
{
  den.schema.host.imports = [
    (
      { config, ... }:
      {
        options.facterReport = lib.mkOption {
          type = lib.types.raw;
          readOnly = true;
          description = "This host's hardware report, from nixos-facter (see core.facter).";
          default = rootPath + "/modules/hosts/${config.name}/facter.json";
        };
      }
    )
  ];
}
