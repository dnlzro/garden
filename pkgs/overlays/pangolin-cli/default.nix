# nixpkgs' pangolin-cli, with completions.patch: shell completion skips the
# CLI's startup work.
#
# On macOS, version 0.23.0 prints a one-time "companion mode" notice at startup,
# then waits for Pangolin's Mac app. When nixpkgs builds the completion scripts,
# that notice is all `pangolin completion <shell>` prints, so the scripts were
# just the notice, and Fish choked on `pangolin ` trying to load them. The same
# startup work would also run on every Tab, since completion calls
# `pangolin __complete`.
final: prev: {
  pangolin-cli = prev.pangolin-cli.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./completions.patch ];

    # Fail the build if the Fish completion script comes out as anything but
    # one
    postInstall =
      old.postInstall
      + final.lib.optionalString (final.stdenv.buildPlatform.canExecute final.stdenv.hostPlatform) ''
        grep -q '^complete -c pangolin' $out/share/fish/vendor_completions.d/pangolin.fish
      '';
  });
}
