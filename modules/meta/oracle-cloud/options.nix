{
  config,
  den,
  garden,
  lib,
  ...
}:
{
  options.garden.oracle-cloud = {
    hosts = lib.mkOption {
      type = lib.types.listOf lib.types.raw;
      readOnly = true;
      default = lib.filter (host: host.hasAspect den.aspects.core.oracle-cloud) garden.hosts;
      description = "Every host that includes the `core.oracle-cloud` aspect.";
    };
    region = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "The Oracle Cloud home region (e.g., ca-toronto-1).";
    };
    tenancy = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "The tenancy's OCID.";
    };
    user = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "The OCID of the user that the API key belongs to.";
    };
  };

  # Set in Pleasance (see ./default.nix), so kept out of generated files
  config.garden.privateValues = lib.filterAttrs (_: value: value != null) {
    "Oracle Cloud tenancy" = config.garden.oracle-cloud.tenancy;
    "Oracle Cloud user" = config.garden.oracle-cloud.user;
  };
}
