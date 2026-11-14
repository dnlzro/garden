{ lib, rootPath, ... }:
let
  description = ''
    Lets the given users log in to a host as root over SSH.

    Uses each user's public SSH key (see the ssh-keys-user battery). Each host
    lists the users it trusts:

      den.aspects.my-host.includes = [
        (den.batteries.root-access [ "alice" ])
      ];

    Evaluation fails if a named user has no key.
  '';

  batteries = import ./_lib.nix { inherit lib rootPath; };

  keyFor =
    user:
    let
      path = (batteries.userKeys user).ssh.pub;
    in
    if builtins.pathExists path then
      path
    else
      throw "root-access: user ${user} has no SSH key at ${lib.removePrefix "${toString rootPath}/" (toString path)} (run `agenix generate`)";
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
