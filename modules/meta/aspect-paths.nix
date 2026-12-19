# A file under modules/aspects names its own aspect, at the path it sits at:
# modules/aspects/apps/foo.nix (or apps/foo/default.nix) writes
# `den.aspects.apps.foo`. Nothing passes the name in, so the `aspect-paths`
# check makes sure each file still defines the aspect its path names, after a
# file moves or an aspect is renamed. (See /docs/aspect-names.md.)
#
# Like import-tree, the check skips anything under a folder or file whose name
# starts with `_`. It also skips files named `flake-checks.nix`, which hold an
# aspect's flake checks, not the aspect.
{ config, lib, ... }:
let
  # The aspect a file under `dir` should define, as a list of names
  expectedPath =
    dir: file:
    let
      # Only used for names, which can't refer to store paths (as they do when
      # `dir` is an input's path)
      relative = builtins.unsafeDiscardStringContext (
        lib.removePrefix (toString dir + "/") (toString file)
      );
      segments = lib.splitString "/" (lib.removeSuffix ".nix" relative);
    in
    {
      inherit relative;
      path = if lib.last segments == "default" then lib.init segments else segments;
      skipped = lib.any (lib.hasPrefix "_") segments || baseNameOf relative == "flake-checks.nix";
    };

  files =
    dir:
    map (expectedPath dir) (lib.filter (lib.hasSuffix ".nix") (lib.filesystem.listFilesRecursive dir));

  mismatches = lib.concatMap (
    dir:
    map (file: "${file.relative} should define den.aspects.${lib.concatStringsSep "." file.path}") (
      lib.filter (file: !file.skipped && !lib.hasAttrByPath file.path config.den.aspects) (files dir)
    )
  ) config.garden.aspectDirectories;
in
{
  options.garden.aspectDirectories = lib.mkOption {
    type = lib.types.listOf (lib.types.either lib.types.path lib.types.str);
    description = ''
      Folders whose files each define the aspect at their path, for the
      `aspect-paths` check.
    '';
  };

  config = {
    garden.aspectDirectories = [ ../aspects ];

    perSystem =
      { pkgs, ... }:
      {
        checks.aspect-paths =
          lib.throwIf (mismatches != [ ])
            "These files under modules/aspects (here or in Pleasance) don't define the aspect their path names:\n${lib.concatLines mismatches}"
            (pkgs.writeText "aspect-paths" "");
      };
  };
}
