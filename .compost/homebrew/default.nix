{ den, inputs, ... }:
let
  user = "homebrew";
in
{
  flake-file.inputs.nix-homebrew.url = "github:zhaofengli/nix-homebrew";

  den.aspects.darwin.homebrew.darwin = {
    imports = [ inputs.nix-homebrew.darwinModules.nix-homebrew ];

    nix-homebrew = {
      inherit user;
      enable = true;
      autoMigrate = true;
    };

    homebrew = {
      inherit user;
      enable = true;
      global.autoUpdate = false;
      onActivation = {
        cleanup = "zap";
        upgrade = true;
      };
    };
  };

  den.classes.homebrew = { };

  den.policies.homebrew-to-darwin = _: [
    (den.lib.policy.route {
      fromClass = "homebrew";
      intoClass = "darwin";
      path = [ "homebrew" ];
    })
  ];

  den.schema.host.includes = [ den.policies.homebrew-to-darwin ];
}
