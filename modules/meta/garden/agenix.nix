# Configure where agenix's keys are kept. Shared by secrets.agenix and the
# scripts that install a host's identity (see ../bootstrap and ../install-host).
{ lib, ... }:
{
  options.garden.agenix = {
    identityPath = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      description = "Where a host's agenix identity is installed on the host.";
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
