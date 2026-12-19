# Home Manager activation step for secrets.agenix. Fails, before anything is
# written, if a secret's `path` is taken by a file agenix doesn't own. See
# checkTargets in ./agenix.nix.
#
# Takes three arguments per symlinked secret: its name, its `path`, and where
# its link should point.

if (($# % 3 != 0)); then
	echo "usage: check-agenix-targets [<name> <path> <link target>]..." >&2
	exit 64
fi

collisions=()
while (($# > 0)); do
	name=$1 target=$2 expected=$3
	shift 3
	if [[ -L "$target" ]]; then
		if [[ "$(readlink -- "$target")" != "$expected" ]]; then
			collisions+=("Existing link '$target' would be clobbered by agenix secret '$name'")
		fi
	elif [[ -e "$target" ]]; then
		collisions+=("Existing file '$target' would be clobbered by agenix secret '$name'")
	fi
done

if [[ ${#collisions[@]} -gt 0 ]]; then
	errorEcho "Please move or delete the files below, then try again."
	for collision in "${collisions[@]}"; do
		errorEcho "$collision"
	done
	exit 1
fi
