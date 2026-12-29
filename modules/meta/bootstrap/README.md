# Bootstrap

Sets up a freshly installed host from this flake, on the host itself. Once its OS is installed (and, on NixOS, once its users exist), run this as root with your security key plugged in:

```sh
sudo nix run github:dnlzro/garden#bootstrap \
  --override-input pleasance path:/var/empty -- <host>
```

Evaluating this flake fetches Pleasance, which the host can't do until it's bootstrapped. The override stubs Pleasance out.

The script:

1. Installs the host's agenix identity (see `secrets.agenix`), decrypting it with your security key. It skips this if the identity is already in place.
2. Switches to the host's configuration without the private inputs (see `garden.bootstrap.privateInputs`). This gets agenix to decrypt the host's own credentials for them (for example, `core.pleasance-key`).
3. Switches again, with everything.

Then, at sign-in, each user's checkouts (this flake and Pleasance) are cloned with their own SSH key (see `core.checkouts`).

If the host includes `core.impermanence`, but its OS installer left `/nix` in the root filesystem, the script needs two runs. The first makes the `persist`, `cache`, and `nix` subvolumes, copies the host's state and `/nix` to them, and sets up the new system for the next boot. Reboot as soon as it asks, since later changes may be lost, then run it again to finish. The disk must be btrfs, with the root filesystem in a subvolume named `root`.

It's safe to run again if it stops partway, or to replace the host's current identity.

## Notes

- This is for hosts that run their own OS installer (macOS, Asahi). NixOS hosts installed with [`install-host`](../install-host) don't need it, since their identity is copied onto the new disk, and their configuration is built where Pleasance can be fetched.
- Everything comes from the revision that `nix run` fetched (`main`, by default). Push the host, its keys, and its rekeyed secrets first.
- On macOS, it only needs Nix installed. It runs `darwin-rebuild` from this flake's nix-darwin, so it works before nix-darwin is installed.
