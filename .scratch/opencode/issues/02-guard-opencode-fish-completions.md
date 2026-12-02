# 02: Only write opencode's fish completions when fish is enabled

**Status:** needs-triage

**Source:** a static audit of `8c45267` (formerly TODO.md §1). Unverified: confirm against the current code before acting.

Opencode writes fish completions unconditionally (`modules/aspects/apps/ai/opencode/default.nix`). Guard them with `lib.mkIf config.programs.fish.enable`, matching the pattern used elsewhere (`modules/aspects/apps/ghostty/default.nix`).
