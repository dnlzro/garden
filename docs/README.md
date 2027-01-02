# Docs

New to the flake? Start with the [README](../README.md), which walks through how it's laid out and how a host is put together.

## Aspects

- [Aspect catalogue](catalogue/README.md): every aspect, with what it's for, generated from their descriptions.
- [Settings](catalogue/settings.md): every setting that aspects take from a Host or User, generated from their declarations.
- Each Host's aspects, and which of them its Users get: [`aloe`](catalogue/aloe.md), [`dew`](catalogue/dew.md), [`rose`](catalogue/rose.md), and [`rose-linux`](catalogue/rose-linux.md).

## Terms

- [Glossary](../GLOSSARY.md): the words this repo uses for hosts, users, aspects, and the rest, and the words it avoids.

## Notes

- [Gardening](gardening.md): why the flake is called Garden, and why the hosts are named after plants.
- [Meta-configuration](meta.md): what "meta" means here, and what lives in `modules/meta`.
- [Aspect names](aspect-names.md): why each aspect file writes out its own name, instead of getting it from a custom importer.
- [Impermanence](impermanence.md): why hosts wipe their root filesystem at every boot, and why they do it with btrfs.
- [Pleasance](pleasance.md): the private companion flake, and how to try out changes to it.
- [Roles](roles.md): what a role is, which roles there are, and where a host's and a user's choices go.
- [T3 Code](t3code.md): why its frontend comes from a fork, and what to do when T3 Code updates.
- [Local packages](pkgs.md): why local packages follow the `nixpkgs` layout.
- [The chicken or the egg](inputs-chicken-or-the-egg.md): how to add a flake input in the same file that uses it, and what happens while one is missing.

## Tools and how-tos

- [Bootstrap](../modules/meta/bootstrap/README.md): set up a freshly installed host, on the host itself.
- [install-host](../modules/meta/install-host/README.md): install a NixOS host onto a machine over SSH.
- [rose-linux](../modules/hosts/rose-linux/README.md): install NixOS on `rose-linux`.
- [Corten-Matrix](../modules/aspects/services/corten-matrix/README.md): set up the iMessage bridge, and fix common problems.
- [Compost](../.compost/README.md): old config that's out of use but might come back.
