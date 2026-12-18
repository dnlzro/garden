{ den, lib, ... }:
let
  inherit (den.lib.policy) pipe;
in
{
  den.attributes.identity = {
    description = ''
      Author identity for version-control tools, as `{ name, email }`. Each
      user must emit exactly one; `apps.git` and `apps.jj` read it.
    '';
    type = lib.types.submodule {
      options = {
        name = lib.mkOption { type = lib.types.str; };
        email = lib.mkOption { type = lib.types.str; };
      };
    };
  };

  den.policies.single-identity =
    { user, ... }:
    [
      (pipe.from "identity" [
        (pipe.for (
          values:
          if builtins.length values == 1 then
            values
          else
            throw "identity: user ${user.userName} must have exactly one identity, got ${toString (builtins.length values)}"
        ))
      ])
    ];

  den.schema.user.includes = [ den.policies.single-identity ];
}
