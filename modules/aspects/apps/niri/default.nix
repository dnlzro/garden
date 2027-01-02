{ den, ... }:
{
  den.aspects.apps.niri = {
    description = ''
      Niri, a scrollable-tiling Wayland compositor for NixOS, with its
      default key bindings. Its config is linked in place so you can edit it
      without a rebuild.

      It comes from this flake's nixpkgs, even on a host that's built on another
      one (like `rose-linux`), since the global shortcuts in Vicinae's settings
      need Niri 26.12.

      Its side bar is made with Quickshell, and shows a map of the workspaces and
      their columns, the time and date in binary, the volume, and the battery. The
      volume moves with what's playing. Point at a part to read it, scroll on the
      volume to change it, or click for a menu: a calendar at the top, and Wi-Fi,
      Keep awake, and power modes at the bottom. Mod+B switches between Peek, where
      the bar is always there, and Tuck, where it hides when windows need the space.

      The bar also places windows. The first one in a workspace fills it, a second one
      shares it, and any after that get half the screen. Floating windows start in the
      middle from top to bottom, and can't take up more than half of the screen's width
      or 80% of its height. Mod+Alt+U, I, J, and K snap the focused one to a corner, and
      Mod+C centres it. The exceptions are in `bar/Floats.qml`, like Bitwarden's
      pop-out, which goes in the top right corner of the browser window that opened it.

      The volume and brightness keys show the new level as a line in the gap below
      the windows, or in a small tab on top of a full-screen window.
    '';

    includes = [ den.aspects.core.wayland-session ];

    nixos =
      { inputs', ... }:
      {
        # An overlay, so that core.mac-trackpad can still override the package
        nixpkgs.overlays = [
          (_: _: {
            niri = inputs'.nixpkgs.legacyPackages.niri.overrideAttrs (old: {
              patches = (old.patches or [ ]) ++ [
                # Keeps the window rules' `scroll-factor` from slowing mouse wheels
                ./wheel-scroll-factor.patch
                # Keeps the login screen on the display until the bar covers it
                ./wait-for-layer.patch
              ];
            });
          })
        ];

        programs.niri = {
          enable = true;
          # Use the GTK file chooser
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
          cava
          playerctl
          quickshell
        ];

        xdg.configFile = {
          "niri/config.kdl" = mkSymlink ./config.kdl;
          "quickshell/niri" = mkSymlink ./bar;
        };
      };
  };
}
