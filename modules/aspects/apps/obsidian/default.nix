{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      { config, ... }:
      let
        # TODO: Collect all Obsidian vaults (i.e., under a certain directory) at runtime
        vaults = [
          "Documents/Obsidian/Work"
          "Documents/Obsidian/Personal"
        ];
      in
      {
        programs.obsidian.enable = true;

        # Configure shared hotkeys across all vaults
        #
        home.file = lib.listToAttrs (
          map (
            vault:
            lib.nameValuePair "${vault}/.obsidian/hotkeys.json" (
              config.lib.file.mkRelativeSymlink ./hotkeys.json
            )
          ) vaults
        );
      };
  };
}
