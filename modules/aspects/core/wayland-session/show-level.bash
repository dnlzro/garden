# Show a new level on screen for a moment, in Niri's side bar:
#
#   show-level volume|microphone|brightness|keyboard <percent> [muted]
kind=$1
percent=$2
muted=${3:-}

# The keys still work without the bar
timeout 1 qs -c niri ipc call bar level "$kind" "$percent" "$([[ $muted ]] && echo true || echo false)" &>/dev/null || true
