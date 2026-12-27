# install-host

Installs a NixOS host from this flake onto a machine over SSH, using [nixos-anywhere](https://github.com/nix-community/nixos-anywhere). This wipes the machine's disks using the host's disko layout. With your security key plugged in:

```sh
nix run .#install-host -- <host> root@<address>
```

The machine can be booted from sapling (see `modules/hosts/sapling`), or be running any Linux that nixos-anywhere can kexec from (for example, a cloud VM's stock image).

It decrypts the host's agenix identity (see `secrets.agenix`), then has nixos-anywhere copy it onto the new disk before installing. The configuration is evaluated and built on your machine, where Pleasance can be fetched, so the host doesn't need the [bootstrap](../bootstrap). Extra arguments go to nixos-anywhere.

Before building, nixos-anywhere writes the machine's hardware report to `modules/hosts/<host>/facter.json` (see `core.facter`), replacing any old one. To only write the report, without wiping anything (for example, to find the disk's ID for disko), stop after booting the installer:

```sh
nix run .#install-host -- kexec <host >root@ <address >--phases
```

A host that includes `core.comin` follows `main` once it's installed, so push the host, its hardware report, its keys, and its rekeyed secrets.
