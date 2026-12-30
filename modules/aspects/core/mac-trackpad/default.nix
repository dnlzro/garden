{
  den.aspects.core.mac-trackpad = {
    description = ''
      Makes the pointer and two-finger scrolling accelerate like on macOS when
      you use a trackpad in Sway or Hyprland, with the acceleration curves and
      speeds from a MacBook Air. Sway's `pointer_accel` and Hyprland's
      `sensitivity` scale the pointer, and 0 is the same speed as macOS. Their
      `scroll_factor` scales scrolling.
    '';

    nixos =
      { pkgs, ... }:
      let
        # Only for these two, since everything that uses libinput would otherwise
        # need to be rebuilt
        libinput = pkgs.libinput.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [ ./libinput.patch ];
        });
      in
      {
        programs.sway.package = pkgs.sway.override {
          sway-unwrapped = pkgs.sway-unwrapped.override {
            inherit libinput;
            wlroots_0_20 = pkgs.wlroots_0_20.override { inherit libinput; };
          };
        };

        programs.hyprland.package = pkgs.hyprland.override {
          inherit libinput;
          aquamarine = pkgs.aquamarine.override { inherit libinput; };
        };
      };
  };
}
