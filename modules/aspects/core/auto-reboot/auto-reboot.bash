# Reboots if a deployment needs it, unless something is in the way.
#
# Set by Nix:
#   ATTEMPTED      where to remember what was last tried
#   BOOT           where the boot partition is mounted
#   HAS_COMIN      non-empty if comin deploys to this host
#   INSTALLED      a file that exists if boot entries were installed since the
#                  last boot
#   REQUIRED_URLS  array of URLs that must all respond before rebooting
#   WAIT_MINUTES   how long to wait for whatever is in the way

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

next_entry() {
	local id path
	id=$(sed --quiet 's/^preferred \(nixos-[0-9a-f]*\)\.conf$/\1/p' "$BOOT/loader/loader.conf")
	# The number of tries left can be in the name (e.g., nixos-abc+2.conf)
	for path in "$BOOT/loader/entries/$id.conf" "$BOOT/loader/entries/$id"+*.conf; do
		if [[ -n $id && -e $path ]]; then
			echo "$path"
			return
		fi
	done
	echo "couldn't find what's set to boot next" >&2
	return 1
}

pending() {
	local next=$1 current wanted
	[[ $next != "$booted" ]] || return 0
	current=$(readlink -f /run/current-system)
	if [[ $next != "$current" ]]; then
		# Either it was only set to boot next (comin does this if it isn't safe
		# to switch to), or something else is being tested since. A reboot would
		# undo the test.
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
	local comin unit url inhibitors sessions state

	if ! fallback-entry >/dev/null; then
		echo "there's no generation to go back to if the new one doesn't boot"
		return
	fi

	if [[ -n $HAS_COMIN ]]; then
		if ! comin=$(comin status --json 2>/dev/null); then
			echo "comin isn't responding"
			return
		fi
		state=$(jq --raw-output '
			if .builder.is_evaluating or .builder.is_building or .deployer.is_deploying then "busy"
			else .deployer.deployment.status // "unknown" end' <<<"$comin")
		case $state in
		done) ;;
		busy)
			echo "comin is busy"
			return
			;;
		*)
			echo "comin's last deployment didn't succeed (its status is \"$state\")"
			return
			;;
		esac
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

	for url in "${REQUIRED_URLS[@]}"; do
		if ! curl --silent --fail --location --max-time 15 --output /dev/null "$url"; then
			echo "$url is unreachable"
			return
		fi
	done
}

for ((waited = 0; ; waited++)); do
	entry=$(next_entry)
	next=$(sed --quiet 's|^options init=\([^ ]*\)/init .*|\1|p' "$entry")
	if [[ -z $next ]]; then
		echo "couldn't read $entry" >&2
		exit 1
	fi

	booted=$(readlink -f /run/booted-system)

	# It's out of tries (e.g., nixos-abc+0-2.conf), so systemd-boot skips it
	if [[ $next != "$booted" && $entry =~ \+0(-[0-9]+)?\.conf$ ]]; then
		# Someone else may have rebooted into it
		change "$next" >"$ATTEMPTED"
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

	if [[ -e $ATTEMPTED && $wanted == "$(<"$ATTEMPTED")" ]]; then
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
		echo "not rebooting tonight: $reason"
		exit 0
	fi
	echo "waiting: $reason"
	sleep 60
done

echo "rebooting"
echo "$wanted" >"$ATTEMPTED"
sync "$ATTEMPTED"
if systemctl reboot; then
	# Shutting down stops this
	sleep 300
fi
# It was never tried, so let a later night try it
rm "$ATTEMPTED"
echo "couldn't reboot" >&2
exit 1
