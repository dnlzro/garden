# T3 Code's managed policy

This flake doesn't configure T3 Code through its managed policy (https://github.com/pingdotgg/t3code/blob/main/docs/user/managed-policy.md). `apps.ai.t3code` symlinks `settings.json` from the repo into `~/.t3/userdata`, and turns off auto-update and telemetry with environment variables.

## Why this is out of scope

The managed policy is meant for administrators rolling out defaults and locks to other people's machines, and it fits a single user's dotfiles poorly:

- **One way only:** the app never writes to the policy, so changes made in Settings go to `~/.t3/userdata/settings.json` and never make it back to the repo. The symlink gets them there.
- **Machine-wide and root-owned:** the file goes in `/Library/Application Support/T3Code/policy.json` (or `/etc/t3code/policy.json` on Linux), so it would be set by nix-darwin or NixOS rather than the user's Home Manager config.
- **Read at startup only.**
- **Fragile across updates:** T3 Code refuses to start if the policy is invalid or uses a key it doesn't know, so a T3 Code downgrade, or a policy written for a newer version, stops the app.

The two things it would add (`limits.telemetry: false` and `limits.updates.mode: "off"`) are already covered by `T3CODE_TELEMETRY_ENABLED` and `T3CODE_DISABLE_AUTO_UPDATE`. If locking settings ever matters (e.g., a shared machine), that's when to revisit it.

## Prior requests

- [app-layer/06: Use t3code's managed policy for settings](../.scratch/app-layer/issues/06-t3code-managed-policy.md)
