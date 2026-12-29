# Fails a switch that would hide files. impermanence mounts a kept directory's
# copy, in /persist or /cache, over the directory. Without a copy, it mounts an
# empty one, so the files seem to vanish. The next boot then deletes them.
#
# Set by Nix:
#
#   KEPT  every kept path, each followed by where it's kept

hidden=()
for ((i = 0; i < ${#KEPT[@]}; i += 2)); do
	path=${KEPT[i]} copy=${KEPT[i+1]}${KEPT[i]}

	if [[ -e $copy || -L $path || ! -e $path ]] || mountpoint -q "$path"; then
		continue
	fi
	if [[ -d $path ]]; then
		[[ -n $(ls -A "$path") ]] || continue
	else
		[[ -s $path ]] || continue
	fi
	hidden+=("$path -> $copy")
done

if ((${#hidden[@]} > 0)); then
	printf >&2 '\e[1;31merror: these paths have data that is not kept yet, aborting activation\e[0m\n'
	printf >&2 '  %s\n' "${hidden[@]}"
	printf >&2 'Stop whatever uses each one, copy it over with "cp -a --reflink=auto", then\n'
	printf >&2 'switch again (see core.impermanence).\n'
	exit 1
fi
