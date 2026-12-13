# Writes Ardia's config folder (see
# https://github.com/ardia-browser/ardia/blob/main/spec/config.md):
#
#   config.json         `settings`, and the theme below if there is one
#   themes/nix.json     `theme`
#   hooks.json          `hooks`, the automation rules Ardia runs itself
#
# NOTE: On macOS, Ardia always reads ~/.config/ardia, whatever XDG_CONFIG_HOME
# says, so the paths here don't follow `xdg.configHome`.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;

  cfg = config.programs.ardia;
  json = pkgs.formats.json { };

  configDir = ".config/ardia";
  themeName = "nix";
in
{
  options.programs.ardia = {
    enable = lib.mkEnableOption "Ardia's config files";

    settings = mkOption {
      inherit (json) type;
      default = { };
      example = {
        sidebarSide = "right";
        shortcuts.newTab = "cmd+shift+n";
      };
      description = ''
        Settings for config.json. Ardia skips (and shows a toast for) any key
        that isn't on its allowlist, which leaves out anything that grants
        control or sends data somewhere (e.g., `cliControl`,
        `customSearchEngines`).
      '';
    };

    theme = mkOption {
      inherit (json) type;
      default = { };
      example = {
        layout.hide = [ "newTab" ];
      };
      description = ''
        A theme (colours, type, metrics, layout and icons). Every key is
        optional; a block left out is Ardia's own look.
      '';
    };

    hooks = mkOption {
      type = types.listOf json.type;
      default = [ ];
      description = ''
        Automation hooks for hooks.json. Privileged ones (e.g., link routing)
        stay off until approved in Settings › Advanced › Automation, and need
        approving again whenever they change.
      '';
    };

    defaults = mkOption {
      type = types.attrsOf types.anything;
      default = { };
      description = ''
        Keys for Ardia's macOS preferences domain (`com.ardia.browser`), such
        as Sparkle's update settings.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    home.file = {
      "${configDir}/config.json".source = json.generate "ardia-config.json" (
        { inherit (cfg) settings; } // lib.optionalAttrs (cfg.theme != { }) { theme = themeName; }
      );

      "${configDir}/themes/${themeName}.json" = lib.mkIf (cfg.theme != { }) {
        source = json.generate "ardia-theme.json" cfg.theme;
      };

      "${configDir}/hooks.json" = lib.mkIf (cfg.hooks != [ ]) {
        source = json.generate "ardia-hooks.json" { inherit (cfg) hooks; };
      };
    };

    targets.darwin.defaults."com.ardia.browser" = lib.mkIf (cfg.defaults != { }) cfg.defaults;
  };
}
