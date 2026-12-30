{ den, ... }:
{
  den.aspects.apps.niri = {
    description = ''
      Niri, a scrollable-tiling Wayland compositor for NixOS, with its default
      look and key bindings. You pick between it and `apps.sway` at the login
      screen. Its config is linked in place so you can edit it without a rebuild.

      It comes from this flake's nixpkgs, even on a host that's built on another
      one (like `rose-linux`), since the global shortcuts in Vicinae's settings
      need Niri 26.12.

      It brings `apps.sway`, since it uses the same lock screen, terminal, and
      wob HUD. Waybar is its status bar.
    '';

    includes = [ den.aspects.apps.sway ];

    nixos =
      { inputs', ... }:
      {
        # An overlay, so that core.mac-trackpad can still override the package
        nixpkgs.overlays = [
          (_: _: {
            niri = inputs'.nixpkgs.legacyPackages.niri.overrideAttrs (old: {
              # Keeps the window rules' `scroll-factor` from slowing mouse wheels
              patches = (old.patches or [ ]) ++ [ ./wheel-scroll-factor.patch ];
            });
          })
        ];

        programs.niri = {
          enable = true;
          # Use the GTK file chooser, like in Sway and Hyprland
          useNautilus = false;
        };

        # Niri's module turns this on, along with an SSH agent, for every session
        services.gnome.gnome-keyring.enable = false;

        # Niri's module makes it the default session
        services.displayManager.defaultSession = null;
      };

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
          "niri/config.kdl" = mkSymlink ./config.kdl;
          "niri/waybar.jsonc" = mkSymlink ./waybar.jsonc;
        };
      };
  };
}
