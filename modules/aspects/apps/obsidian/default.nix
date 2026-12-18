{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    Install Obsidian, with appearance and hotkeys shared by every vault
    directly under the directory in the user's `apps.obsidian.vaultsDirectory`
    setting (required). Each activation links every vault's
    `.obsidian/appearance.json` and `.obsidian/hotkeys.json` to the shared
    copies in `~/.config/obsidian-shared`, so a new vault gets them at the
    next switch. A vault that already has its own copy of a file keeps it, with
    a warning; move the file aside to use the shared one.
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    settings.vaultsDirectory = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "Documents/Obsidian";
      description = ''
        Directory that holds your Obsidian vaults, each directly inside it. A
        relative path is relative to your home directory. Required for every
        user who includes `apps.obsidian`.
      '';
    };

    includes = with den.aspects; [
      (den.batteries.unfree [ "obsidian" ])
      # Fonts are named in ./appearance.json
      fonts.cultivar
      fonts.unifora
    ];

    homeManager =
      { config, user, ... }:
      let
        inherit (config.lib.file) mkSymlink;

        cfg = lib.getAttrFromPath aspectPath user.settings;
        vaultsDir =
          if cfg.vaultsDirectory == null then
            throw "apps.obsidian: user ${user.name} includes apps.obsidian, but doesn't set where their vaults are. Set `settings.apps.obsidian.vaultsDirectory` on the user (e.g., in `den.users.${user.name}`)."
          else if lib.hasPrefix "/" cfg.vaultsDirectory then
            cfg.vaultsDirectory
          else
            "${config.home.homeDirectory}/${cfg.vaultsDirectory}";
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
