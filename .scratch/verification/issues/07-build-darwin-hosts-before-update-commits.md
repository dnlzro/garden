# 07: Build darwin hosts before the update job commits

**Status:** needs-triage

**Related:** [verification/01: Run `nix flake check` on every push](01-flake-check-on-push.md)

**Source:** a static audit of `8c45267` (formerly TODO.md §7). Unverified: confirm against the current code before acting.

`nix flake check` only evaluates darwin hosts, so an update that evaluates but doesn't build (a broken nixpkgs bump, a bad package hash) still lands on main, and only fails at rose's nightly upgrade.

GitHub's macOS runners cost 10x minutes on a private repo, so add a self-hosted macOS runner, and have `update`'s `verify` build `darwinConfigurations.*.config.system.build.toplevel` on it (`pkgs/by-name/update/script.bash`, `modules/meta/ci/default.nix`).
