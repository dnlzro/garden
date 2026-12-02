{
  aspectPath,
  den,
  lib,
  ...
}:
let
  description = ''
    The Gram editor (a Zed fork), as EDITOR and VISUAL, with its settings and
    keymap symlinked. On macOS, its data lives in $XDG_DATA_HOME/gram, as on Linux.
    It can be made the default for text files (see macos.file-handlers).
  '';
in
{
  den.aspects = lib.setAttrByPath aspectPath {
    inherit description;

    includes = with den.aspects; [
      integrations.gram-opencode
      # Named in ./settings.jsonc
      fonts.cultivar
      fonts.unifora
    ];

    homeManager = { config, pkgs, ... }: {
      home.packages = [ pkgs.gram ];

      home.sessionVariables = {
        EDITOR = "${lib.getExe pkgs.gram} --wait";
        VISUAL = "${lib.getExe pkgs.gram} --wait";
      };

      # Set Gram's global settings
      #
      # NOTE: Gram layers settings in the order...
      #
      #   built-in defaults < global_settings.jsonc < settings.jsonc
      #
      # Since Gram only *reads* global_settings.jsonc, Nix can own it while
      # settings.jsonc still stays editable.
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
    # latter to the former, so it's in the same place everywhere.
    #
    # NOTE: Gram's `--user-data-dir` flag would also move its config out of
    # `~/.config/gram`, and isn't passed when Gram is opened from the Dock or
    # Finder, so a symlink is the only option
    homeDarwin =
      { config, lib, ... }:
      let
        library = "${config.home.homeDirectory}/Library/Application Support/Gram";
        data = "${config.xdg.dataHome}/gram";
      in
      {
        home.file."Library/Application Support/Gram".source = config.lib.file.mkOutOfStoreSymlink data;

        # Runs before the checks, since the link's target must exist for
        # checkSymlinkTargets to pass, and Home Manager won't replace an
        # existing directory with a link. Moves data from before the link, once.
        home.activation.moveGramData =
          lib.hm.dag.entryBefore [ "checkSymlinkTargets" "checkLinkTargets" ]
            ''
              library=${lib.escapeShellArg library}
              data=${lib.escapeShellArg data}

              if [[ -d $library && ! -L $library ]]; then
                if [[ -e $data ]]; then
                  errorEcho "moveGramData: both $library and $data exist; merge them by hand, then remove $library"
                  exit 1
                fi
                noteEcho "Moving $library to $data"
                run mkdir -p "$(dirname "$data")"
                run mv "$library" "$data"
              fi
              run mkdir -p "$data"

              unset library data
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
