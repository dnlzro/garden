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

See `modules/meta/bootstrap` for what the bootstrap does.
