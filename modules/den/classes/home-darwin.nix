{ den, lib, ... }:
{
  # Home Manager config that only applies on darwin hosts, and is silently
  # dropped elsewhere. macOS-only aspects (`macos.*`) use it instead of
  # `homeManager`, so including one on a Linux host is a no-op.
  #
  # NOTE: Option declarations must stay in `homeManager`, since other aspects
  # may set them on every host (e.g., see macos.launchd-env).
  den.classes.homeDarwin.description = "Home Manager modules for darwin hosts";

  den.policies.homeDarwin-to-homeManager =
    { host, ... }:
    lib.optional (host.class == "darwin") (
      den.lib.policy.route {
        fromClass = "homeDarwin";
        intoClass = "homeManager";
        path = [ ];
      }
    );

  # Routes fire at user scope, where `host` is available
  den.schema.user.includes = [ den.policies.homeDarwin-to-homeManager ];
}
