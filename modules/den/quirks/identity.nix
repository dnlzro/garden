{ den, ... }:
let
  inherit (den.lib.policy) pipe;
in
{
  den.quirks.identity = {
    description = "Author identity (name and email) for version-control tools. Every user has exactly one, so consumers (apps.git and apps.jj) take `builtins.head identity`.";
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
