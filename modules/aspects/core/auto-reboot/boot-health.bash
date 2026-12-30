# Checks that a newly booted generation works. If it doesn't, and it hasn't
# worked before, this restarts to try it again or to go back.
#
# Set by Nix:
#   ATTEMPTED       where auto-reboot remembers what was last tried
#   BLESS_BOOT      path to systemd-bless-boot
#   HEALTH_URLS     array of URLs, at least one of which must respond
#   HEALTH_MINUTES  how long the generation has to start working
#   LAST_WORKING    the profile that holds the last generation that worked
#   SSH_PORT        the port that the SSH server listens on
#   UNPROVEN        a file that stops systemd from marking this generation as good

problem() {
	local banner='' url
	if ! { exec 3<>"/dev/tcp/127.0.0.1/$SSH_PORT"; } 2>/dev/null; then
		echo "SSH isn't listening"
		return
	fi
	read -r -t 10 -u 3 banner || true
	exec 3>&-
	if [[ $banner != SSH-* ]]; then
		echo "SSH isn't responding"
		return
	fi

	for url in "${HEALTH_URLS[@]}"; do
		if curl --silent --fail --location --max-time 15 --output /dev/null "$url"; then
			return
		fi
	done
	echo "the internet is unreachable"
}

booted=$(readlink -f /run/booted-system)

while true; do
	reason=$(problem)
	[[ -n $reason ]] || break
	if ((SECONDS >= HEALTH_MINUTES * 60)); then
		break
	fi
	sleep 5
done

if [[ -z $reason ]]; then
	# A fix may have been deployed in the meantime, so the booted generation may
	# still be broken. Failing here would make every switch until the next boot
	# fail too.
	if [[ $(readlink -f /run/current-system) != "$booted" ]]; then
		echo "another generation is running now, so not recording that this one works"
		touch "$UNPROVEN"
		exit 0
	fi
	echo "this generation works"
	if [[ $(readlink -f "$LAST_WORKING") != "$booted" ]]; then
		# Whatever auto-reboot last tried either worked or has been replaced
		rm -f "$ATTEMPTED"
		if ! { nix-env --profile "$LAST_WORKING" --set "$booted" &&
			nix-env --profile "$LAST_WORKING" --delete-generations old; }; then
			echo "couldn't record that it works" >&2
		fi
	fi
	exit 0
fi

echo "this generation doesn't work: $reason" >&2
# A generation that has worked before has unlimited tries, so restarting it could
# go on forever (e.g., while the internet is down)
if [[ $(readlink -f "$LAST_WORKING") == "$booted" ]]; then
	echo "it worked before, so not restarting" >&2
	exit 1
fi
# This fails if a deployment has renamed the running generation's boot entry
tries=$("$BLESS_BOOT" status) || tries=unknown
case $tries in
indeterminate)
	echo "restarting, to try it again" >&2
	systemctl reboot
	;;
dirty | unknown)
	# That was its last try, or the next boot is into a newer generation
	if fallback-entry >/dev/null; then
		echo "restarting, to leave this generation" >&2
		systemctl reboot
	else
		echo "there's no generation to go back to" >&2
	fi
	;;
esac
exit 1
