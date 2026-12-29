# Impermanence

With `core.impermanence`, a host starts from an empty root filesystem at every boot, and keeps only the state that an aspect declares. Anything that isn't in this flake disappears, so nothing builds up unnoticed. Easier backups and reinstalls are a bonus. Security isn't a goal.

The [aspect's description](../modules/aspects/core/impermanence/default.nix) covers how to declare state, and what catches state that nobody declared. This page covers why it's set up this way.

## Why btrfs

- **One way to wipe.** The Aurora Installer sets `rose-linux` up with a btrfs root, and ZFS can lag behind its kernel (as of December 2026, nixpkgs marks ZFS as broken there). Using btrfs everywhere means there's only one wipe to trust.
- **It's part of the kernel**, so an update can't leave a host unable to mount its own root.
- **Not tmpfs**, since `dew` only has 2 GB of memory.
- **Not ext4**, since it has no cheap way to swap in an empty root.

ZFS is still a good fit for bulk storage on separate disks, where its encryption per dataset is more useful. A host whose ZFS disks are missing can still boot, and be reached over SSH.

## Why `/home` is kept

A home directory's state is spread over many apps, and forgetting to declare some of it could lose real work.

## Not set up yet

- **Backups.** `/persist` survives a reboot, but not a dead disk. A backup only needs to cover `/persist` and `/home`.
- **Disk encryption.** btrfs has none of its own, so it would be LUKS underneath, with a TPM or passphrase to unlock it. It can be added with a reinstall, or in place while the host is offline. Keep a passphrase and a copy of the LUKS header somewhere else: the TPM can't unlock the disk in another machine, and without a header, the data is gone.

_See [modules/aspects/core/impermanence](../modules/aspects/core/impermanence)._
