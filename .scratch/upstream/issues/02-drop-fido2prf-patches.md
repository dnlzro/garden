# 02: Drop `age-plugin-fido2prf-fixed`'s `fixes.patch` once upstream fixes both bugs

**Status:** needs-triage

**Source:** a static audit of `8c45267` (formerly TODO.md §5, §10). Unverified: confirm against the current code before acting.

`pkgs/by-name/age-plugin-fido2prf-fixed/package.nix` carries `fixes.patch`, which fixes two bugs (see the header comment there): the shadowed `err` that broke keys with a PIN (FiloSottile/typage#68), and building against age 1.3.2. Drop it once upstream fixes both, for example by merging FiloSottile/typage#66.

`prompts.patch` is a UX addition, not a fix, so it isn't covered by this issue.
