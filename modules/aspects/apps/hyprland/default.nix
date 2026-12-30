{ den, ... }:
{
  den.aspects.apps.hyprland = {
    description = ''
      Hyprland, a tiling Wayland compositor for NixOS, with its default look and
      key bindings. You pick between it and `apps.sway` at the login screen. Its
      config is linked in place so you can edit it without a rebuild.

      It brings `apps.sway`, since it uses the same lock screen, terminal, and
      SwayOSD, which has its stock look here. Waybar is its status bar.

      Unlike in Sway, the global shortcuts in Vicinae's settings work.
    '';

    includes = [ den.aspects.apps.sway ];

    nixos.programs.hyprland.enable = true;

    homeManager =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        inherit (config.lib.file) mkSymlink;

        # `apps.sway` styles SwayOSD to blend into Sway's bar, so only use that
        # outside Hyprland. This checks for Hyprland itself, since systemd's
        # environment can still be from the last session.
        swayosd = config.services.swayosd;
        swayosd-server = pkgs.writeShellApplication {
          name = "swayosd-server-for-session";
          runtimeInputs = [
            pkgs.procps
            swayosd.package
          ];
          text = ''
            if pgrep --euid "$UID" --full '^Hyprland( |$)' >/dev/null; then
              exec swayosd-server
            fi
            exec swayosd-server --style ${swayosd.stylePath} --top-margin ${toString swayosd.topMargin}
          '';
        };
      in
      {
        home.packages = with pkgs; [
          playerctl
          waybar
        ];

        systemd.user.services.swayosd.Service.ExecStart = lib.mkForce (lib.getExe swayosd-server);

        xdg.configFile = {
          "hypr/hyprland.lua" = mkSymlink ./hyprland.lua;
          "waybar/config.jsonc" = mkSymlink ./waybar.jsonc;
        };
      };
  };
}
