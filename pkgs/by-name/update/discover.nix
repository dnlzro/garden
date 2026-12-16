# Finds the flake's own packages that have a `passthru.updateScript`, and wraps
# each script in an executable, the way nixpkgs'
# `maintainers/scripts/update.nix` runs them. It skips overrides of nixpkgs
# packages, since their `meta.position` and source are in nixpkgs.
#
# `update` evaluates this at runtime, against the flake it's updating.
#
# NOTE: This reads `legacyPackages` over `packages`, because
# `pkgsFilterByPlatforms` (in modules/meta/pkgs.nix) drops packages that don't
# build on the current platform from `packages` only. So a Linux machine can
# still update darwin-only packages.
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
