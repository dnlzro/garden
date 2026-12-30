{
  den.aspects.core.mac-trackpad = {
    description = ''
      Makes the pointer and two-finger scrolling accelerate like on macOS when
      you use a trackpad in Sway, Hyprland, or Niri, with the acceleration
      curves and speeds from a MacBook Air. Mice get macOS's pointer
      acceleration too, but their scroll wheels don't change. Sway's
      `pointer_accel`, Hyprland's `sensitivity`, and Niri's `accel-speed` scale
      the pointer, and 0 is the same speed as macOS. Their scroll factors scale
      scrolling.
    '';

    nixos =
      { pkgs, ... }:
      let
        # Only for these three, since everything that uses libinput would otherwise
        # need to be rebuilt
        libinput = pkgs.libinput.overrideAttrs (old: {
          patches = (old.patches or [ ]) ++ [ ./libinput.patch ];
          # GitLab sometimes serves this `.tar.gz` compressed with bzip2.
          # Recompressing it with gzip gives the file Aurora's hash expects.
          src = old.src.overrideAttrs {
            postFetch = ''
              if bzip2 -t "$out" 2>/dev/null; then
                bzip2 -dc "$out" | gzip -n -6 > "$TMPDIR/recompressed"
                mv "$TMPDIR/recompressed" "$out"
              fi
            '';
          };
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

        programs.niri.package = pkgs.niri.override { inherit libinput; };
      };
  };
}
