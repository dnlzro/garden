{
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
      description = "Every den host on Oracle Cloud (i.e., the ones that include the core.oracle-cloud aspect).";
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
}
