log() {
	printf '%s comin-nightly: %s\n' "$(date '+%F %T')" "$*"
}

fail() {
	log "failed: $*"
	COMIN_PHASE=nightly COMIN_STATUS=failed COMIN_ERROR_MSG="$*. See /var/log/comin.log" "$NOTIFY" || true
	exit 1
}

# Whether comin is busy or an activation it started is still going
busy() {
	comin status --json 2>/dev/null | jq --exit-status '
		.fetcher.is_fetching or .builder.is_evaluating or .builder.is_building
		or .deployer.is_deploying' >/dev/null ||
		pgrep -f -- '-darwin-system-[^/]*/activate$' >/dev/null
}

settle() {
	local idle=0 waited=0
	while ((idle < IDLE_SECONDS && waited < $1)); do
		if busy; then idle=0; else idle=$((idle + 10)); fi
		sleep 10
		waited=$((waited + 10))
	done
	((idle >= IDLE_SECONDS))
}

stop() {
	launchctl kill TERM "system/$LABEL" 2>/dev/null || true
}

if pmset -g batt | grep -q "'Battery Power'"; then
	charge=$(pmset -g batt | grep -Eo '[0-9]+%' | head -n 1 | tr -d %)
	if [[ ${charge:-0} -lt $MIN_BATTERY ]]; then
		log "on battery at ${charge}% (minimum ${MIN_BATTERY}%); skipping"
		exit 0
	fi
fi

log "starting comin"
trap stop EXIT
launchctl kickstart "system/$LABEL" || fail "couldn't start comin"
# `comin fetch` exits 0 even when comin isn't listening, so check instead with
# `comin status`
started=
for ((i = 0; i < 30; i++)); do
	if comin status >/dev/null 2>&1; then
		started=1
		break
	fi
	sleep 2
done
[[ -n $started ]] || fail "comin didn't start"
comin fetch >/dev/null

settle 3600 || log "comin is still busy after an hour; stopping it anyway"

errors=$(comin status --json 2>/dev/null | jq --raw-output '
	.fetcher.git_repository_status.remotes[]?
	| select((.fetch_error_msg // "") != "")
	| "\(.name): \(.fetch_error_msg)"') || true
[[ -z $errors ]] || fail "couldn't fetch (${errors//$'\n'/; })"

log "stopping comin"
