{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    Install Obsidian, with settings shared by every vault directly under
    `~/notes`. Home Manager manages the shared settings in
    `~/.config/obsidian-shared`, and links each vault's `.obsidian/` files to
    them. Vaults are found at activation time.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = with den.aspects; [
      (den.batteries.unfree [ "obsidian" ])
      # Fonts are named in ./appearance.json
      fonts.cultivar
      fonts.unifora
    ];

    homeManager =
      { config, ... }:
      let
        inherit (config.lib.file) mkSymlink;

        vaultsDir = "${config.home.homeDirectory}/notes";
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
