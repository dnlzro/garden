{
  lib,
  den,
  ...
}:
{
  den.default.includes = [
    # NOTE: Keep this here, not in `den.schema.user.includes`. Its darwin config
    # has to land on the host, and Den is ending its default of letting a user's
    # aspects do that (see https://den.denful.dev/explanation/crossing-scopes/).
    den.aspects.core.define-user
    den.batteries.inputs'
    den.batteries.self'
  ];

  den.schema.host.includes = [
    den.aspects.secrets.agenix.hosts
    den.aspects.secrets.ssh-keys.hosts
    den.aspects.core.pleasance-key
    den.aspects.core.hostname
  ];

  # The `core` and `macos` ones are only Home Manager config, so a host with no
  # users has no use for them
  den.schema.user.includes = [
    den.aspects.core.checkouts
    den.aspects.core.home-symlinks
    den.aspects.core.xdg
    den.aspects.macos.launchd-env
    den.aspects.secrets.agenix.users
    den.aspects.secrets.ssh-keys.users
  ];

  den.default.darwin.system.stateVersion = lib.mkDefault 6;

  den.default.nixos.system.stateVersion = lib.mkDefault "26.11";

  den.default.homeManager.home.stateVersion = lib.mkDefault "26.11";
}
