{ lib, rootPath, ... }:
let
  description = ''
    Lets the given users log in to a host as root over SSH.

    Each user's public key lives at `modules/users/<user>/ssh.pub`. Each host
    lists the users it trusts:

      den.aspects.my-host.includes = [
        (den.batteries.root-access [ "alice" ])
      ];

    Evaluation fails if a named user has no key.
  '';

  keyFor =
    user:
    let
      path = rootPath + "/modules/users/${user}/ssh.pub";
    in
    if builtins.pathExists path then
      path
    else
      throw "root-access: user ${user} has no SSH key at modules/users/${user}/ssh.pub";
in
{
  den.batteries.root-access = {
    inherit description;

    __functor = _self: users: _: {
      name = "root-access(${lib.concatStringsSep "," users})";

      nixos.users.users.root.openssh.authorizedKeys.keyFiles = map keyFor users;
    };
  };
}
