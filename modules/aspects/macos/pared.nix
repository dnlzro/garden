{
  aspectPath,
  lib,
  inputs,
  ...
}:
{
  flake-file.inputs.pared.url = "github:4evy/pared";

  den.aspects = lib.setAttrByPath aspectPath {
    homeManager = {
      imports = [ inputs.pared.homeManagerModules.default ];
      programs.pared = {
        enable = true;
        # Disable all AI features by default
        defaultState = false;
      };

      # macOS 27 denies writes to com.apple.MobileSMS, so skip it to avoid an error
      #
      # TODO: Test without this override; things may have changed since adding
      targets.darwin.defaults."com.apple.MobileSMS" = lib.mkForce { };
    };
  };
}
