{
  den.aspects.core.mac-trackpad = {
    description = ''
      Makes the pointer accelerate like on macOS when you use a trackpad in Sway,
      with the acceleration curve and tracking speed from a MacBook Air. Sway's
      `pointer_accel` scales it, and 0 is the same speed as macOS.
    '';

    nixos =
      { pkgs, ... }:
      let
        # Only for Sway, since everything that uses libinput would otherwise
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
      };
  };
}
