{
  aspectPath,
  config,
  lib,
  ...
}:
let
  description = ''
    Lets the given users log in to a host as root over SSH.

    Uses each user's public SSH key (see secrets.ssh-keys). Each host
    lists the users it trusts:

      den.aspects.my-host.includes = [
        (den.aspects.core.root-access [ "alice" ])
      ];

    Evaluation fails if a named user has no key.
  '';

  # Users are declared per host, so look on every host for one by name
  allUsers = lib.concatMap (host: lib.attrValues host.users) (
    lib.concatMap lib.attrValues (lib.attrValues config.den.hosts)
  );

  keyFor =
    name:
    let
      user = lib.findFirst (
        u: u.name == name
      ) (throw "root-access: no host has a user named ${name}") allUsers;
      path = user.keys.ssh.pub;
    in
    if builtins.pathExists path then
      path
    else
      throw "root-access: user ${name} has no SSH key at ${toString path} (run `agenix generate`)";
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    __functor = _self: users: _: {
      name = "root-access(${lib.concatStringsSep "," users})";

      nixos.users.users.root.openssh.authorizedKeys.keyFiles = map keyFor users;
    };
  };
}
