# 03: Drop comin's nix-darwin fixes once upstream has them

**Status:** needs-triage

**Source:** a static audit of `8c45267` (formerly TODO.md §8). Unverified: confirm against the current code before acting.

rose deploys with comin (`core.comin`). Until upstream catches up, `core.comin` carries fixes for nix-darwin (each checked: patches apply and build on rose, comin's tests pass, and the workaround was tested with throwaway launchd agents):

- [ ] [nlewo/comin#239](https://github.com/nlewo/comin/pull/239) (`patches/darwin-activate-user.patch`): every deploy fails on current nix-darwin, which no longer builds `activate-user`.
- [ ] [nlewo/comin#232](https://github.com/nlewo/comin/pull/232) (`patches/darwin-system-profile.patch`): comin doesn't set the system profile, so a reboot comes back on the last manual switch.
- [ ] [nlewo/comin#231](https://github.com/nlewo/comin/pull/231): when a deployment changes comin's own plist, activation unloads comin and dies with it. Worked around with `AbandonProcessGroup` and redirecting activation output (see the comment in `core.comin`); remove both once this is merged.

Each patch is skipped automatically once upstream has it. If upstream merges a different fix instead, building comin fails at the patch step; delete that patch then.
