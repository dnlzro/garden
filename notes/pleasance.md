From the Oxford English Dictionary:

> **_pleasance_**
>
> an enclosure or secluded part of a garden

`pleasance` is a private input to this flake. It provides any files or configuration that I don't want to (or can't) host on a public repository. For example, personally identifiable information, or proprietary fonts.

Importantly, private isn't the same as secret. Files in `pleasance` aren't encrypted, so they're only meant for things I'd rather not publish. Passwords, API keys, etc. should be encrypted with agenix instead.
