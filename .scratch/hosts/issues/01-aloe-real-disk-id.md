# 01: Set aloe's real disk ID

**Status:** needs-triage

**Related:** [hosts/03: Install a host's age key when using nixos-anywhere](03-host-key-with-nixos-anywhere.md)

**Source:** a TODO comment in `modules/hosts/aloe/default.nix`, removed when this issue was filed.

aloe's disko main disk is still the placeholder `/dev/disk/by-id/nvme-CHANGE-ME` (`modules/hosts/aloe/default.nix`). Replace it with the real disk, from `ls -l /dev/disk/by-id` on the installer.
