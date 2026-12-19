{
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
  den.aspects.apps.obsidian = {
    inherit description;

    settings.vaultsDirectory = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      # Required, but null by default, so the aspect can say where to set it
      default = null;
      defaultText = lib.literalMD "none, required";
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
      {
        config,
        pkgs,
        user,
        ...
      }:
      let
        inherit (config.lib.file) mkSymlink;

        cfg = user.settings.apps.obsidian;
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

        linkVaults = pkgs.writeShellApplication {
          name = "link-obsidian-vaults";
          runtimeEnv = {
            VAULTS_DIR = vaultsDir;
            SHARED_DIR = sharedDir;
            SHARED = shared;
          };
          # Home Manager's `run`, `warnEcho`, and so on
          excludeShellChecks = [ "SC1091" ];
          text = config.lib.bash.initHomeManagerLib + builtins.readFile ./link-vaults.bash;
        };
      in
      {
        programs.obsidian.enable = true;

        xdg.configFile."obsidian-shared/appearance.json" = mkSymlink ./appearance.json;
        xdg.configFile."obsidian-shared/hotkeys.json" = mkSymlink ./hotkeys.json;

        home.activation.linkObsidianVaults = config.lib.dag.entryAfter [ "linkGeneration" ] ''
          ${lib.getExe linkVaults}
        '';
      };
  };
}
