# Clones each missing checkout, retrying a few times (see core.checkouts).
# Exits non-zero if any clone failed.
#
# Set by Nix:
#
#   CHECKOUTS  each checkout's path and URL, in turn, parents first
#   USE_JJ     `true` to clone with `jj git clone --colocate`, otherwise with
#              `git clone`

if [[ $USE_JJ == true ]]; then
	cloneCommand=(jj git clone --colocate)
else
	cloneCommand=(git clone)
fi
failed=0

clone() {
	local path=$1 url=$2 attempt

	if [[ -e "$path/.git" || -e "$path/.jj" ]]; then
		return
	fi
	if [[ -e "$path" && -n "$(ls -A "$path")" ]]; then
		echo "$path exists, but isn't a checkout; leaving it alone" >&2
		return
	fi

	mkdir -p "$(dirname "$path")"
	for attempt in 1 2 3 4 5; do
		echo "Cloning $url to $path (attempt $attempt)" >&2
		if "${cloneCommand[@]}" "$url" "$path"; then
			return
		fi
		sleep 30
	done

	echo "Couldn't clone $url to $path" >&2
	failed=1
}

for ((i = 0; i < ${#CHECKOUTS[@]}; i += 2)); do
	clone "${CHECKOUTS[i]}" "${CHECKOUTS[i+1]}"
done
exit "$failed"
