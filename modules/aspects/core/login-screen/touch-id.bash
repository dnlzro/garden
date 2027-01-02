# Waits for a finger or for the login screen to cancel, whichever is first.
#
# PAM runs this as root before it asks for a password, and signs PAM_USER in if
# it succeeds. greetd can't interrupt a login that's waiting for a finger, so
# without a way to cancel, a typed password would have to wait too. The login
# screen cancels by writing to $CANCEL, and only it can.
#
# Each line of output reaches the login screen as a message.

# Whatever's asking doesn't know how to cancel, such as a text login
[[ -e $RUNNING ]] || exit 1

# Opening it for reading and writing doesn't wait for the other side
exec {cancel}<>"$CANCEL"
# Left over from an earlier login
while read -r -t 0.01 -N 1 -u "$cancel"; do :; done

results=
# Stops the check, if there is one
trap '[[ -z $results ]] || kill "$verify" 2>/dev/null || true' EXIT
trap 'exit 1' TERM

mismatches=0
errors=0

while ((mismatches < MAX_MISMATCHES && errors < 3)); do
	result=
	started=
	# If this script dies, so does the check. Otherwise, it would keep the sensor.
	exec {results}< <(exec setpriv --pdeathsig KILL fprintd-verify -f any "$PAM_USER" {cancel}<&- 2>/dev/null)
	verify=$!

	while true; do
		# Only reads once there's a line. A read that times out partway through one
		# loses the start of it, and with that, the sensor's result.
		while read -r -t 0 -u "$results"; do
			# The check ended
			read -r -u "$results" line || break 2
			case $line in
			"Verify started!")
				started=1
				echo "touch-id: ready"
				;;
			"Verify result: "*) result=${line#Verify result: } ;;
			esac
		done
		# Short enough that the sensor doesn't wait either
		if read -r -t 0.05 -N 1 -u "$cancel"; then
			exit 1
		fi
	done
	exec {results}<&-

	status=0
	wait "$verify" || status=$?
	results=

	if ((status == 0)) && [[ $result == "verify-match (done)" ]]; then
		echo "touch-id: match"
		exit 0
	elif [[ $result == "verify-no-match (done)" ]]; then
		mismatches=$((mismatches + 1))
		errors=0
		echo "touch-id: no match"
	else
		# Such as when the machine slept, or too many wrong fingers
		[[ -z $started ]] || echo "touch-id: stopped"
		errors=$((errors + 1))
		sleep 0.5
	fi
done

echo "touch-id: off"
exit 1
