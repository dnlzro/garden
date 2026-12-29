# Copies kept state into /persist and /cache, before a switch that starts
# keeping it. Skips anything that already has a copy.
#
# Set by Nix:
#
#   KEPT  every kept path, each followed by where it's kept

((EUID == 0)) || {
	echo "copy-state: run this as root (e.g., with sudo)" >&2
	exit 1
}

for ((i = 0; i < ${#KEPT[@]}; i += 2)); do
	path=${KEPT[i]} store=${KEPT[i+1]}

	mountpoint -q "$store" || {
		echo "copy-state: $store isn't mounted" >&2
		exit 1
	}
	if [[ -e $store$path || -L $path || ! -e $path ]] || mountpoint -q "$path"; then
		continue
	fi

	echo "$path -> $store$path"
	# `--parents` also copies the owner and mode of each folder above it
	(cd / && cp -a --parents --reflink=auto ".$path" "$store/")
done
sync
