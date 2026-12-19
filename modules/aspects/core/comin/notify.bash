# comin's build and deploy hook, which shows a notification. comin runs it as
# root, with `COMIN_*` variables describing what happened.
#
# Set by Nix:
#
#   NOTIFY_USER  the user to show the notification to

sha=${COMIN_GIT_SHA:-}
sha=${sha:0:12}
subject=${COMIN_GIT_MSG:-}
subject=${subject%%$'\n'*}
case "${COMIN_PHASE:-}/${COMIN_STATUS:-}" in
deploy/done) message="Deployed $sha: $subject" ;;
deploy/failed) message="Deploying $sha failed: ${COMIN_ERROR_MSG:-unknown error}" ;;
build/failed) message="Building $sha failed: ${COMIN_ERROR_MSG:-unknown error}" ;;
nightly/failed) message="Nightly deploy failed: ${COMIN_ERROR_MSG:-unknown error}" ;;
*) exit 0 ;;
esac

uid=$(/usr/bin/id -u "$NOTIFY_USER")
/bin/launchctl asuser "$uid" /usr/bin/sudo --user="$NOTIFY_USER" -- \
	/usr/bin/osascript \
	-e 'on run argv' \
	-e 'display notification (item 2 of argv) with title (item 1 of argv)' \
	-e 'end run' \
	"comin" "$message" >/dev/null 2>&1 || true
