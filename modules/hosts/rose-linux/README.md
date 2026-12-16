# rose-linux

## Installing

1. Install NixOS with the Aurora installer, using the minimal profile. Name the user `daniel` in the first-boot setup.
2. Plug in a security key, then run:

   ```sh
   sudo nix run github:dnlzro/garden#bootstrap \
     --override-input pleasance path:/var/empty -- rose-linux
   ```

See `modules/meta/bootstrap` for what the bootstrap does.
