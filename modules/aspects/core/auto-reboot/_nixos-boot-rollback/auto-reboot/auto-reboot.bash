# Reboots if a deployment needs it, unless something is in the way.
#
# Set by Nix:
#   ATTEMPTED     where to remember what was last tried
#   BLOCKERS      associative array of programs that print a reason not to
#                 reboot, by name
#   INSTALLED     a file that exists if boot entries were installed since the
#                 last boot
#   LAST_WORKING  the profile that holds the last generation that worked
#   WAIT_MINUTES  how long to wait for whatever is in the way

# Stop, rather than reboot, if a command in $(...) fails
shopt -s inherit_errexit

# switch-to-configuration holds this while it runs
lock=/run/nixos/switch-to-configuration.lock

# Leaves out kernel parameters, although they also need a reboot to change
boot_parts() {
	readlink -f "$1"/{kernel,initrd,kernel-modules}
}

# What rebooting into a generation would change: its boot parts, or the generation
# itself if those are already running
change() {
	local parts
	parts=$(boot_parts "$1")
	if [[ $parts != "$(boot_parts /run/booted-system)" ]]; then
		echo "$parts"
	else
		echo "$1"
	fi
}

# e.g., last-working-7-link. Nix raises the number each time another generation
# works, even if that one has worked before.
last_working_link() {
	readlink "$LAST_WORKING" || echo none
}

# Remembers what was tried, and what had last worked by then. Once another
# generation has worked, this no longer counts.
remember() {
	{
		last_working_link
		echo "$1"
	} >"$ATTEMPTED"
}

pending() {
	local next=$1 current wanted
	[[ $next != "$booted" ]] || return 0
	current=$(readlink -f /run/current-system)
	if [[ $next != "$current" ]]; then
		# Either it was only set to boot next (e.g., comin does this if it isn't
		# safe to switch to), or something else is being tested since. A reboot
		# would undo the test.
		if [[ -n $(find /run/current-system -newer "$INSTALLED") ]]; then
			return
		fi
	fi

	wanted=$(change "$next")
	if [[ $wanted != "$current" ]]; then
		echo "$wanted"
	fi
}

blocker() {
	local inhibitors name reason sessions state unit

	if ! fallback-entry >/dev/null; then
		echo "there's no generation to go back to if the new one doesn't boot"
		return
	fi

	if [[ -e $lock ]] && ! flock --nonblock "$lock" true; then
		echo "a switch is running"
		return
	fi

	for unit in nix-gc nix-optimise; do
		state=$(systemctl show --property ActiveState --value "$unit.service")
		if [[ $state == activating ]]; then
			echo "$unit is running"
			return
		fi
	done

	# Each user with a session also has a "manager" one, which can outlast it
	sessions=$(loginctl list-sessions --json=short |
		jq --raw-output '[.[] | select(.class | startswith("user")) | .user] | unique | join(", ")')
	if [[ -n $sessions ]]; then
		echo "someone is logged in ($sessions)"
		return
	fi

	inhibitors=$(systemd-inhibit --list --json=short |
	jq --raw-output '
			[.[] | select((.mode | startswith("block")) and (.what | split(":") | index("shutdown")))
			| "\(.who): \(.why)"] | join(", ")')
	if [[ -n $inhibitors ]]; then
		echo "shutdown is blocked ($inhibitors)"
		return
	fi

	for name in "${!BLOCKERS[@]}"; do
		if ! reason=$(timeout --kill-after=5 60 "${BLOCKERS[$name]}"); then
			echo "couldn't check \"$name\""
			return
		fi
		if [[ -n $reason ]]; then
			echo "$reason"
			return
		fi
	done
}

if [[ -e $ATTEMPTED && $(head --lines 1 "$ATTEMPTED") != "$(last_working_link)" ]]; then
	rm "$ATTEMPTED"
fi

for ((waited = 0; ; waited++)); do
	entry=$(next-entry)
	next=$(sed --quiet 's|^options init=\([^ ]*\)/init .*|\1|p' "$entry")
	if [[ -z $next ]]; then
		echo "couldn't read $entry" >&2
		exit 1
	fi

	booted=$(readlink -f /run/booted-system)

	# It's out of tries (e.g., nixos-abc+0-2.conf), so systemd-boot skips it
	if [[ $next != "$booted" && $entry =~ \+0(-[0-9]+)?\.conf$ ]]; then
		# Someone else may have rebooted into it
		remember "$(change "$next")"
		echo "$next didn't work, so not rebooting into it; to try it again, delete $ATTEMPTED and $entry, and redeploy it" >&2
		exit 1
	fi

	if [[ ! -e $INSTALLED && $next != "$booted" ]]; then
		echo "$next is set to boot, but someone picked another generation; not rebooting" >&2
		exit 1
	fi

	wanted=$(pending "$next")
	if [[ -z $wanted ]]; then
		echo "no reboot needed"
		exit 0
	fi

	if [[ -e $ATTEMPTED && $wanted == "$(tail --lines +2 "$ATTEMPTED")" ]]; then
		echo "already rebooted for this, but it didn't work; to try again, delete $ATTEMPTED" >&2
		exit 1
	fi

	reason=$(blocker)
	if [[ -z $reason ]]; then
		# Keep a switch from starting while this shuts down. A half-finished one
		# could leave no generation to go back to.
		mkdir -p "$(dirname "$lock")"
		exec 9>>"$lock"
		if flock --nonblock 9; then
			break
		fi
		exec 9>&-
		reason="a switch is running"
	fi
	if ((waited >= WAIT_MINUTES)); then
		echo "not rebooting this time: $reason"
		exit 0
	fi
	echo "waiting: $reason"
	sleep 60
done

echo "rebooting"
remember "$wanted"
sync "$ATTEMPTED"
if systemctl reboot; then
	# Shutting down stops this
	sleep 300
fi
# It was never tried, so let a later run try it
rm "$ATTEMPTED"
echo "couldn't reboot" >&2
exit 1
