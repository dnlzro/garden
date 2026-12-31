# Show a new level on screen for a moment, in Niri's side bar or else in wob:
#
#   show-level volume|microphone|brightness|keyboard <percent> [muted]
kind=$1
percent=$2
muted=${3:-}

if [[ -v NIRI_SOCKET ]] &&
	timeout 1 qs -c niri ipc call bar level "$kind" "$percent" "$([[ $muted ]] && echo true || echo false)" &>/dev/null; then
	exit
fi

sock="${XDG_RUNTIME_DIR:-}/wob.sock"
if [[ -p $sock ]]; then
	printf '%s\n' "$percent${muted:+ muted}" >"$sock" || true
fi
