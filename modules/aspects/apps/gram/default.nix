{ aspectPath, lib, ... }: {
  den.aspects = lib.setAttrByPath aspectPath {
    homeManager = { config, pkgs, ... }: {
      home.packages = [ pkgs.gram ];

      home.sessionVariables = {
        EDITOR = "${lib.getExe pkgs.gram} --wait";
        VISUAL = "${lib.getExe pkgs.gram} --wait";
      };

      # OpenCode can only read editor state (open file, selection) from Zed when
      # ZED_TERM=true. Gram is a Zed fork with the same database schema, so it
      # can support the same editor integration as long as we set the right
      # environment variables.
      #
      # NOTE: Gram only saves selections when `restore_on_startup` isn't set to
      # "empty_tab"
      programs.fish.interactiveShellInit = ''
        if test "$TERM_PROGRAM" = gram
          set -gx ZED_TERM true
          set -gx OPENCODE_ZED_DB "$HOME/Library/Application Support/Gram/db/0-stable/db.sqlite"
        end
      '';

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
