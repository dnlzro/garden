{
  den.aspects.core.mac-trackpad = {
    description = ''
      Makes the pointer and two-finger scrolling accelerate like on macOS when
      you use a trackpad in Niri, with the acceleration curves and speeds from a
      MacBook Air. Mice get macOS's pointer acceleration too, but their scroll
      wheels don't change. Niri's `accel-speed` scales the pointer, and 0 is the
      same speed as macOS. Its `scroll-factor` scales scrolling.
    '';

    nixos =
      { pkgs, ... }:
      let
        # Only for Niri, since everything that uses libinput would otherwise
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
        programs.niri.package = pkgs.niri.override { inherit libinput; };
      };
  };
}
