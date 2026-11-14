{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager =
      { config, ... }:
      let
        inherit (config.lib.file) mkSymlink;

        # Every vault directly under this directory gets the shared settings.
        # Vaults are found at activation time, so their names (some of which
        # are private) never have to appear in this repo.
        vaultsDir = "${config.home.homeDirectory}/Documents/Obsidian";

        # Shared settings live in one Home Manager-managed place, and each
        # vault's `.obsidian/` links to it
        sharedDir = "${config.xdg.configHome}/obsidian-shared";

        # TODO: Is there anything else I want shared across all vaults? Probably
        # themes, and *some* plugins (is it even possible to share only *some*
        # plugins?)
        shared = [ "hotkeys.json" ];
      in
      {
        programs.obsidian.enable = true;

        xdg.configFile."obsidian-shared/hotkeys.json" = mkSymlink ./hotkeys.json;

        home.activation.linkObsidianVaults = config.lib.dag.entryAfter [ "linkGeneration" ] ''
          shopt -s nullglob
          for config in ${lib.escapeShellArg vaultsDir}/*/.obsidian; do
            [[ -d "$config" ]] || continue
            for name in ${lib.escapeShellArgs shared}; do
              link="$config/$name"
              target=${lib.escapeShellArg sharedDir}/"$name"

              [[ "$(readlink "$link" 2>/dev/null)" == "$target" ]] && continue

              # Don't clobber settings a vault already has as a real file
              if [[ -e "$link" && ! -L "$link" ]]; then
                warnEcho "Not linking $link: it already exists. Move it aside to use the shared $name."
                continue
              fi

              verboseEcho "Linking $link"
              run ln -sfn "$target" "$link"
            done
          done
          shopt -u nullglob
        '';
      };
  };
}
