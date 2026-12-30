{ den, ... }:
{
  den.aspects.apps.hyprland = {
    description = ''
      Hyprland, a tiling Wayland compositor for NixOS, with its default look and
      key bindings. You pick between it and `apps.sway` at the login screen. Its
      config is linked in place so you can edit it without a rebuild.

      It brings `apps.sway`, since it uses the same lock screen, terminal, and
      wob HUD. Waybar is its status bar.

      Unlike in Sway, the global shortcuts in Vicinae's settings work.
    '';

    includes = [ den.aspects.apps.sway ];

    nixos.programs.hyprland.enable = true;

    homeManager =
      {
        config,
        pkgs,
        ...
      }:
      let
        inherit (config.lib.file) mkSymlink;
      in
      {
        home.packages = with pkgs; [
          playerctl
          waybar
        ];

        xdg.configFile = {
          "hypr/hyprland.lua" = mkSymlink ./hyprland.lua;
          "waybar/config.jsonc" = mkSymlink ./waybar.jsonc;
        };
      };
  };
}
