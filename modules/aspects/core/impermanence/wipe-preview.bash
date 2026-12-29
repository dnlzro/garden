# Lists the undeclared files that the next boot would delete. Leaves out empty
# files, and links that NixOS or systemd makes.
#
# Set by Nix:
#
#   DEVICE    the btrfs filesystem's device
#   DECLARED  every path that an aspect declares

usage() {
	cat <<EOF
Usage: wipe-preview [--old [<name>]]

Lists the files that the next boot would delete, because no aspect declares
them (see core.impermanence).

  --old           List the old roots that were set aside
  --old <name>    List the undeclared files in one of them
EOF
}

undeclared() {
	local root=${1%/} path prune=()
	for path in /boot /cache /dev /home /nix /persist /proc /run /sys /tmp "${DECLARED[@]}"; do
		prune+=(-path "$root$path" -o)
	done
	# `usr/*` is for links like /bin, and `private/*` is for the links that
	# systemd makes to the state of services with `DynamicUser`
	find "$root/" -xdev \( "${prune[@]}" -false \) -prune -o \
		\( -type f -size +0 -o -type l \
		! -lname '/nix/store/*' ! -lname '/etc/static*' ! -lname '/run/*' ! -lname '/proc/*' \
		! -lname '../run*' ! -lname 'usr/*' ! -lname 'private/*' \) \
		-printf '/%P\n' | sort
}

old=false name=""
while (($# > 0)); do
	case "$1" in
	--old)
		old=true
		if (($# > 1)); then
			name=$2
			shift
		fi
		;;
	-h | --help)
		usage
		exit 0
		;;
	*)
		usage >&2
		exit 64
		;;
	esac
	shift
done

((EUID == 0)) || {
	echo "wipe-preview: run this as root (e.g., with sudo)" >&2
	exit 1
}

if [[ $old == false ]]; then
	undeclared /
	exit
fi

top=$(mktemp -d)
mount -t btrfs -o ro,subvolid=5 "$DEVICE" "$top"
trap 'umount "$top"; rmdir "$top"' EXIT

if [[ -z $name ]]; then
	if [[ -d $top/old-roots ]]; then ls "$top/old-roots"; fi
elif [[ $name != */* && -d $top/old-roots/$name ]]; then
	undeclared "$top/old-roots/$name"
else
	echo "wipe-preview: there's no old root named $name" >&2
	exit 1
fi
