# 02: Make sapling's target platform generic

**Status:** needs-triage

**Source:** a TODO comment in `modules/hosts/sapling/default.nix`, removed when this issue was filed.

The sapling installer image hard-codes `nixpkgs.hostPlatform = "x86_64-linux"` (`modules/hosts/sapling/default.nix`). Can it be generic, with the target platform given as an argument to the build command?
