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

    # Ignore Finder metadata files
    #
    # NOTE: jj reads these too, via git's global excludes file
    homeDarwin.programs.git.ignores = [
      ".DS_Store"
      "._*"
    ];
  };
}
