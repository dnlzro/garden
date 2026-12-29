# Flake-level, so the scripts that install a host's identity (../bootstrap and
# ../install-host) can read these too, not only secrets.agenix
{ lib, ... }:
{
  options.garden.agenix = {
    identityPath = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      description = ''
        Where a host's agenix identity is installed on the host. With
        `core.impermanence`, it's under `/persist` (see `host.keys.age.path`).
      '';
      default = "/etc/agenix/identity";
    };

    masterIdentity = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      description = "The everyday master identity (the FIDO2 key), relative to the flake's root.";
      default = ".secrets/pub/fido2prf.pub";
    };
  };
}
