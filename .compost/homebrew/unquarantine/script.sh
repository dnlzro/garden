# shellcheck shell=bash

filter='.casks[] | .artifacts[]? | select(.app? != null) | (.target? // empty)'

/opt/homebrew/bin/brew info --json=v2 --installed --cask |
	jq -r "$filter" |
	while IFS= read -r target; do
		if [ -d "$target" ]; then
			xattr -dr com.apple.quarantine "$target" 2>/dev/null || true
		fi
	done
