{ garden, ... }:
let
  iets = garden.lib.requireInput "iets" "core.iets";
in
{
  flake-file.inputs.iets = {
    url = "github:numtide/iets";
    # Keep iets' own nixpkgs pin, which numtide's cache was built from
    inputs.nixpkgs.autoFollow = false;
  };

  den.aspects.core.iets = {
    description = ''
      iets (https://github.com/numtide/iets), a faster Nix evaluator. It stands
      in for `nix`, `nix-build`, `nix-shell`, and `nix-instantiate`, and hands
      whatever it doesn't support to the real Nix, which still runs the daemon.

      To skip iets for one command, set `IETS_NIX_FALLBACK=always`, e.g., to
      check that both give the same result. `core.comin` always skips it.
    '';

    os =
      { pkgs, ... }:
      let
        package = iets.packages.${pkgs.stdenv.hostPlatform.system}.default;
      in
      {
        # Not iets' own module, which is only for NixOS
        nix.package = iets.lib.mkClassic pkgs package pkgs.nix;
        environment.systemPackages = [ package ];
      };
  };
}
