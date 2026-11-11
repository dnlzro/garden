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
        # TODO: Is there anything else I want shared across all vaults? Probably
        # themes, and *some* plugins (is it even possible to share only *some*
        # plugins?)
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
