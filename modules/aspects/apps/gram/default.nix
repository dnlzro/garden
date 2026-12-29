{
  den,
  lib,
  ...
}:
{
  den.aspects.apps.gram = {
    description = ''
      Gram, a code editor, set as your `EDITOR`. Its settings and keymap are
      linked in place, so you can edit them without a rebuild, and on a Mac, its
      data lives where it would on Linux. It brings the fonts its settings name,
      and works with OpenCode (see `integrations.gram-opencode`).
    '';

    includes = with den.aspects; [
      integrations.gram-opencode
      # Fonts are named in ./settings.jsonc
      fonts.cultivar
      fonts.unifora
    ];

    homeManager =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      {
        home.packages = [ pkgs.gram ];

        # Gram finds fonts by reading fontconfig's files itself, and NixOS's
        # don't mention the user's profile
        fonts.fontconfig.enable = lib.mkIf pkgs.stdenv.hostPlatform.isLinux true;

        # Gram's font cache only notices changes in folders it already lists, so
        # it misses new fonts, which land in new store paths
        home.activation.clearGramFontCache = lib.mkIf pkgs.stdenv.hostPlatform.isLinux (
          lib.hm.dag.entryAfter [ "linkGeneration" "installPackages" ] ''
            run rm -f ${lib.escapeShellArg "${config.xdg.cacheHome}/cosmic-text/fonts.cache"}
          ''
        );

        home.sessionVariables = {
          EDITOR = "${lib.getExe pkgs.gram} --wait";
          VISUAL = "${lib.getExe pkgs.gram} --wait";
        };

        # Gram layers `settings.jsonc` over `global_settings.jsonc`, over its
        # defaults. It never writes `global_settings.jsonc`, so Nix owns that
        # file, and `settings.jsonc` stays editable.
        xdg.configFile."gram/global_settings.jsonc".text = builtins.toJSON {
          lsp = {
            json-language-server.binary = {
              path = lib.getExe pkgs.vscode-json-languageserver;
              arguments = [ "--stdio" ];
            };
          };
        };

        xdg.configFile."gram/settings.jsonc" = config.lib.file.mkSymlink ./settings.jsonc;
        xdg.configFile."gram/keymap.jsonc" = config.lib.file.mkSymlink ./keymap.jsonc;
      };

    # Gram keeps its data (database, extensions, etc.) in `$XDG_DATA_HOME/gram`
    # on Linux, but `~/Library/Application Support/Gram` on macOS. Link the
    # latter to the former, so it's in the same place on all systems.
    #
    # NOTE: Gram's `--user-data-dir` flag would also move its config out of
    # `~/.config/gram`, and Gram doesn't get it when opened from the Dock or
    # Finder. So a symlink is the only option.
    homeDarwin =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        library = "${config.home.homeDirectory}/Library/Application Support/Gram";
        data = "${config.xdg.dataHome}/gram";

        moveData = pkgs.writeShellApplication {
          name = "move-gram-data";
          runtimeEnv = {
            LIBRARY = library;
            DATA = data;
          };
          # Home Manager's `run`, `errorEcho`, and so on
          excludeShellChecks = [ "SC1091" ];
          text = config.lib.bash.initHomeManagerLib + builtins.readFile ./move-data.bash;
        };
      in
      {
        home.file."Library/Application Support/Gram".source = config.lib.file.mkOutOfStoreSymlink data;

        # Runs before the checks, because `checkSymlinkTargets` (from
        # `core.home-symlinks`) fails if the link's target is missing, and
        # Home Manager won't replace an existing directory with a link
        home.activation.moveGramData =
          lib.hm.dag.entryBefore [ "checkSymlinkTargets" "checkLinkTargets" ]
            ''
              ${lib.getExe moveData}
            '';
      };

    file-types = { pkgs, ... }: {
      app = "${pkgs.gram}/Applications/Gram.app";
      utis = [
        "public.plain-text"
        "public.source-code"
      ];
    };

    dock-apps = { pkgs, ... }: [ "${pkgs.gram}/Applications/Gram.app" ];
  };
}
