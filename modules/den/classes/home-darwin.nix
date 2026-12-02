{ den, lib, ... }:
{
  # Home Manager config that only applies on darwin hosts, and is silently
  # dropped elsewhere. macOS-only config should usually be declared in this
  # instead of in the `homeManager` class.
  #
  # TIP: It's better to declare options in `homeManager` (even if only
  # `homeDarwin` uses them) so that other aspects can set them without worrying
  # about which class to use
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
