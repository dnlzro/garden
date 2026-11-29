From the Oxford English Dictionary:

> **_pleasance_**
>
> an enclosure or secluded part of a garden

`pleasance` is a private input to this flake. It provides any files or configuration that I don't want to (or can't) host on a public repository. For example, personally identifiable information, or proprietary fonts.

Importantly, private isn't the same as secret. Files in `pleasance` aren't encrypted, so they're only meant for things I'd rather not publish. Passwords, API keys, etc. should be encrypted with agenix instead.

Its `modules` directory is laid out like this flake's, and is imported the same way: a private aspect at the same path as a public one adds to it (see `modules/meta/pleasance.nix`), and `mkPrivateSymlink` files live at the same path as their links (see `modules/aspects/core/home-symlinks.nix`).
