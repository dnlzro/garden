From the Oxford English Dictionary:

> **_pleasance_**
>
> an enclosure or secluded part of a garden

`pleasance` is a private input to this flake. It provides any files or configuration that I don't want to (or can't) host on a public repository. For example, personally identifiable information, or proprietary fonts.

Importantly, private isn't the same as secret. Files in `pleasance` aren't encrypted, so they're only meant for things I'd rather not publish. Passwords, API keys, etc. should be encrypted with agenix instead.

## Private aspects

`pleasance`'s `modules` directory is laid out like this flake's, and imported the same way. Each private aspect file names its aspect after its path, like the public ones do (see [Aspect names](aspect-names.md)), so it adds to the public aspect at the same path. For example, `pleasance`'s `modules/aspects/apps/browsers/zen/default.nix` defines `den.aspects.apps.browsers.zen`, and adds to the public aspect of the same name.

## Trying out changes

Changes to `pleasance` only apply once they're pushed and the input is updated (`nix flake update pleasance`). To try out local changes first, use `--override-input pleasance path:$PWD/pleasance`. (`git+file:` won't do, since it only sees what's in Git's index, which jj doesn't update.)

_See [modules/meta/pleasance.nix](../modules/meta/pleasance.nix)._
