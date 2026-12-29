# rose-linux

## Installing

1. On macOS (15 or later), download and run the [Aurora Installer](https://github.com/aurora-silicon/aurora-installer/releases/latest) (see [Aurora's download docs](https://aurorasilicon.org/docs/download/)).
2. Choose **NixOS** with the **minimal** profile, follow the installer prompts to resize macOS, and complete the macOS Recovery step when it restarts.
3. Boot into Aurora NixOS and complete the first-boot text wizard. Name the user `daniel`.
4. Plug in a security key, then bootstrap this host's configuration (push any local changes to `main` first, or pass a branch/commit ref):

   ```sh
   sudo nix run github:dnlzro/garden#bootstrap \
   	--override-input pleasance path:/var/empty -- rose-linux
   ```

5. When it asks you to, reboot. Sign in with the password that `daniel-password-hash.age` is the hash of, not the one from the first-boot wizard. Then run the same command again.

See `modules/meta/bootstrap` for what the bootstrap does.

## Volume names

The Aurora Installer names the startup volume `Aurora NixOS`, which is also its name in the startup options, and the data volume `Aurora NixOS - Data`. On rose, they're renamed to `NixOS` and `Data`, to match macOS's `macOS` and `Data`. To rename them after a new install, run this on macOS:

```sh
sudo mount -u -w "/Volumes/Aurora NixOS"
sudo diskutil rename "/Volumes/Aurora NixOS" "NixOS"
sudo diskutil rename "/Volumes/Aurora NixOS - Data" "Data"
# Fix the path in the `aura` recovery command
sudo sed -i '' 's|/Volumes/Aurora NixOS/|/Volumes/NixOS/|g' /Volumes/NixOS/aura
```

- Before using Reset or Update Boot Loader in the Aurora Installer (as of 0.2.0), change the startup volume's name back, or the installer won't recognize it. Rename it again after any Recovery step is done.

  ```sh
  sudo diskutil rename "/Volumes/NixOS" "Aurora NixOS"
  ```

- Leave the EFI partition's name (`EFI - AUROR`) alone. Reset and Update Boot Loader check it too.
- Don't rename the startup volume partway through an `aurora-upgrade`.
- With `aurora-bless --set-boot`, use `NixOS` or `macOS`. `Data` matches both systems.
