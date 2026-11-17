{
  aspectPath,
  lib,
  rootPath,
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

  keys = import ../../_lib/keys.nix { inherit rootPath; };

  keyFor =
    user:
    let
      path = (keys.userKeys user).ssh.pub;
    in
    if builtins.pathExists path then
      path
    else
      throw "root-access: user ${user} has no SSH key at ${lib.removePrefix "${toString rootPath}/" (toString path)} (run `agenix generate`)";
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
