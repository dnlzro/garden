{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      { identity, ... }:
      {
        programs.jujutsu = {
          enable = true;

          settings.user = {
            inherit (builtins.head identity) name email;
          };
        };

        programs.jjui.enable = true;
      };
  };
}
