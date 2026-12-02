{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    Obsidian, with settings (hotkeys and appearance) shared by every vault in
    ~/notes. Each vault's `.obsidian/` gets links to them on activation.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = with den.aspects; [
      (den.batteries.unfree [ "obsidian" ])
      # Named in ./appearance.json
      fonts.cultivar
      fonts.unifora
    ];

    homeManager =
      { config, ... }:
      let
        inherit (config.lib.file) mkSymlink;

        # Every vault directly under this directory gets the shared settings.
        # Vaults are discovered at activation time.
        vaultsDir = "${config.home.homeDirectory}/notes";

        # Shared settings live in one Home Manager-managed place, and each
        # vault's `.obsidian/` links to it
        sharedDir = "${config.xdg.configHome}/obsidian-shared";

        shared = [
          "appearance.json"
          "hotkeys.json"
        ];
      in
      {
        programs.obsidian.enable = true;

        xdg.configFile."obsidian-shared/appearance.json" = mkSymlink ./appearance.json;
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
