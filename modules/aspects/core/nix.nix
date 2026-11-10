{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    os = {
      nix = {
        settings = {
          experimental-features = [
            "nix-command"
            "flakes"
          ];
        };
      };
    };
  };
}
