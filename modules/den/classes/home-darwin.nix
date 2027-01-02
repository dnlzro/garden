{ den, lib, ... }:
let
  # Delivers `class` to Home Manager, only on hosts of class `hostClass`
  toHomeManager =
    class: hostClass:
    { host, ... }:
    lib.optional (host.class == hostClass) (
      den.lib.policy.route {
        fromClass = class;
        intoClass = "homeManager";
        path = [ ];
      }
    );
in
{
  # NOTE: Declare options in `homeManager`, even if only one of these reads
  # them. An option declared in `homeDarwin` doesn't exist on other hosts, so
  # setting it from `homeManager` fails there.
  den.classes.homeDarwin.description = ''
    Home Manager modules for macOS-only config. On other hosts, they're
    dropped without a warning.
  '';
  den.classes.homeLinux.description = ''
    Home Manager modules for Linux-only config. On other hosts, they're
    dropped without a warning.
  '';

  den.policies.homeDarwin-to-homeManager = toHomeManager "homeDarwin" "darwin";
  den.policies.homeLinux-to-homeManager = toHomeManager "homeLinux" "nixos";

  # Den delivers `homeManager` only at user scope, and drops it at host scope.
  den.schema.user.includes = [
    den.policies.homeDarwin-to-homeManager
    den.policies.homeLinux-to-homeManager
  ];
}
