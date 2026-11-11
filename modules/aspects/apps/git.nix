{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      { identity, ... }:
      {
        programs.git = {
          enable = true;

          settings.user = {
            inherit (builtins.head identity) name email;
          };
        };

        programs.lazygit.enable = true;

        home.shellAliases.lg = "lazygit";
      };
  };
}
