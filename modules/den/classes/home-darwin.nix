{ den, lib, ... }:
{
  # Home Manager config that only applies on darwin hosts, and is silently
  # dropped elsewhere. macOS-only config (all of `macos.*`, and the macOS parts
  # of other aspects, e.g., apps.git) goes in it instead of `homeManager`, so it
  # does nothing on Linux hosts.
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
