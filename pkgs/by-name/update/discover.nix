# Finds the flake's own packages that have a passthru.updateScript (skipping
# overrides of nixpkgs packages, whose source actually lives in nixpkgs), and
# wraps each update script in an executable. This replicates the way nixpkgs'
# maintainers/scripts/update.nix runs them.
#
# This gets evaluated by `update` at runtime against the flake being updated.
#
# NOTE: legacyPackages is preferred to packages since it's not filtered by
# platform. This allows a Linux machine to update darwin-only packages.
{ flakeRef, system }:
let
  flake = builtins.getFlake flakeRef;
  pkgs = flake.inputs.nixpkgs.legacyPackages.${system} or (import <nixpkgs> { inherit system; });
  inherit (pkgs) lib;

  output = if flake ? legacyPackages.${system} then "legacyPackages" else "packages";
  root = "${toString flake.outPath}/";

  updatable = lib.filterAttrs (
    _: pkg:
    lib.isDerivation pkg
    && (pkg.passthru.updateScript or null) != null
    && lib.hasPrefix root (pkg.meta.position or "")
  ) (flake.${output}.${system} or { });
in
{
  packages = lib.mapAttrs (name: pkg: {
    attr = "${output}.${system}.${name}";
    inherit (pkg) name;
    pname = pkg.pname or name;
    version = pkg.version or "";
  }) updatable;

  scripts = pkgs.linkFarm "update-scripts" (
    lib.mapAttrsToList (name: pkg: {
      inherit name;
      path =
        let
          script = pkg.passthru.updateScript;
        in
        pkgs.writeShellScript "update-${name}" ''
          exec ${lib.escapeShellArgs (lib.toList (script.command or script))} "$@"
        '';
    }) updatable
  );
}
