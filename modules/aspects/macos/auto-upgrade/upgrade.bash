# Runs as root from launchd; see default.nix. Repo and build steps run as
# $USER_NAME, so the checkout's ownership and the user's SSH key are used as
# usual; only the switch itself needs root.

log() {
	printf '%s %s\n' "$(date '+%F %T')" "$*"
}

as_user() {
	sudo --user="$USER_NAME" --set-home -- env PATH="$PATH" "$@"
}

notify() {
	local uid
	uid=$(id -u "$USER_NAME")
	launchctl asuser "$uid" sudo --user="$USER_NAME" -- osascript \
		-e 'on run argv' \
		-e 'display notification (item 2 of argv) with title (item 1 of argv)' \
		-e 'end run' \
		"Garden" "$1" >/dev/null 2>&1 || true
}

fail() {
	log "failed: $*"
	notify "Nightly upgrade failed: $*. See /var/log/garden-auto-upgrade.log"
	exit 1
}

log "starting"

# Not worth draining a low battery for
if pmset -g batt | grep -q "'Battery Power'"; then
	charge=$(pmset -g batt | grep -Eo '[0-9]+%' | head -n 1 | tr -d %)
	if [[ ${charge:-0} -lt $MIN_BATTERY ]]; then
		log "on battery at ${charge}% (minimum ${MIN_BATTERY}%); skipping"
		exit 0
	fi
fi

cd "$FLAKE_DIR" || fail "no checkout at $FLAKE_DIR"

as_user jj git fetch --remote "$REMOTE" --branch "$BRANCH" || fail "couldn't fetch $TARGET"

# Everything from here on can be undone by restoring this operation
op=$(as_user jj operation log --no-graph --limit 1 --template 'id')
restore() {
	log "restoring the repo to operation ${op:0:12}"
	as_user jj operation restore "$op" || log "restore failed; run: jj operation restore $op"
}

if [[ -z $(as_user jj log --no-graph --revisions "$TARGET & ::@" --template 'commit_id') ]]; then
	log "rebasing local work onto $TARGET"
	as_user jj rebase --branch @ --destination "$TARGET" || {
		restore
		fail "couldn't rebase onto $TARGET"
	}
	if [[ -n $(as_user jj log --no-graph --revisions "($TARGET..@) & conflicts()" --template 'change_id') ]]; then
		restore
		fail "local work conflicts with $TARGET"
	fi
fi

log "building"
if ! system=$(as_user nix build --no-link --print-out-paths "$FLAKE_DIR#$FLAKE_ATTR"); then
	restore
	fail "the build failed"
fi

if [[ $system == "$(readlink /run/current-system)" ]]; then
	log "already running $system"
	exit 0
fi

log "switching to $system"
# Don't let a reload of this daemon interrupt the switch (see default.nix)
trap '' TERM HUP
nix-env --profile /nix/var/nix/profiles/system --set "$system" || fail "couldn't set the system profile"
"$system/activate" || fail "activation failed"
trap - TERM HUP

log "done"
notify "Upgraded overnight to $(as_user jj log --no-graph --revisions "$TARGET" --template 'commit_id.short()')"
