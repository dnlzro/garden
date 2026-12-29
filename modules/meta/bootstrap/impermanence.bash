# Adds the subvolumes that core.impermanence needs to a disk whose OS installer
# left /nix inside the `root` subvolume

# Runs a command with the top of a btrfs filesystem mounted at $top
withTop() {
	local device=$1 top status=0
	shift
	top=$(mktemp -d)
	mount -t btrfs -o subvolid=5 "$device" "$top"
	# Not `"$@" || status=$?`, since `||` turns off `set -e` inside the command
	set +e
	(
		set -e
		"$@"
	)
	status=$?
	set -e
	umount "$top"
	rmdir "$top"
	return "$status"
}

makeSubvolumes() {
	local name
	[[ -d $top/root ]] || die "there's no subvolume named root"
	for name in "$@"; do
		[[ -e $top/$name ]] || btrfs subvolume create "$top/$name"
	done
}

# Makes the `nix` subvolume from a snapshot of the root, which is quicker than
# copying /nix, and takes no more space
makeNixSubvolume() {
	# Left by an earlier try. Nothing uses them, or /nix would be a mount.
	[[ ! -e $top/nix ]] || btrfs subvolume delete "$top/nix"
	[[ ! -e $top/nix.new ]] || btrfs subvolume delete "$top/nix.new"

	sync
	btrfs subvolume snapshot "$top/root" "$top/nix.new"
	cd "$top/nix.new"
	[[ -d nix/store ]]
	# NixOS makes this immutable
	[[ ! -e var/empty ]] || chattr -i var/empty
	find . -mindepth 1 -maxdepth 1 ! -name nix -exec rm -rf {} +
	mv nix old
	find old -mindepth 1 -maxdepth 1 -exec mv -t . {} +
	rmdir old
	cd /
	mv "$top/nix.new" "$top/nix"
	sync
}
