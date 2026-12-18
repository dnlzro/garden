{ den, lib, ... }:
{
  # NOTE: Declare options in `homeManager`, even if only `homeDarwin` reads
  # them. An option declared in `homeDarwin` doesn't exist on other hosts, so
  # setting it from `homeManager` fails there.
  den.classes.homeDarwin.description = ''
    Home Manager modules for macOS-only config. On other hosts, they're
    dropped without a warning.
  '';

  den.policies.homeDarwin-to-homeManager =
    { host, ... }:
    lib.optional (host.class == "darwin") (
      den.lib.policy.route {
        fromClass = "homeDarwin";
        intoClass = "homeManager";
        path = [ ];
      }
    );

  # Den delivers `homeManager` only at user scope, and drops it at host scope.
  den.schema.user.includes = [ den.policies.homeDarwin-to-homeManager ];
}
