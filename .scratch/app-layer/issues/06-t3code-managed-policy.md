# 06: Use t3code's managed policy for settings

**Status:** needs-triage

**Source:** a static audit of `8c45267` (formerly TODO.md §10). Unverified: confirm against the current code before acting.

Use t3code's managed policy (https://github.com/pingdotgg/t3code/blob/main/docs/user/managed-policy.md) for its settings, instead of symlinking `settings.json` into `~/.t3/userdata` (`modules/aspects/apps/ai/t3code/default.nix`).
