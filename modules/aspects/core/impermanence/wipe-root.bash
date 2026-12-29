# Replaces the root subvolume with an empty one. Runs in the initrd, before the
# root filesystem is mounted.
#
# Set by Nix:
#
#   DEVICE          the btrfs filesystem's device
#   ROOT_SUBVOLUME  the root subvolume's name
#   TRIAL           "true" to keep old roots
#   RAN_FILE        a file that stops this from running twice in one boot

# First, so that not even a failed run is repeated
touch "$RAN_FILE"

top=/run/wipe-root
mkdir -p "$top"
mount -t btrfs -o subvolid=5 "$DEVICE" "$top"
trap 'umount "$top"' EXIT

old_roots=$top/old-roots
mkdir -p "$old_roots"

# Move the old root aside, rather than deleting it here, so that losing power
# partway never leaves a half-deleted root in place
if [[ -e $top/$ROOT_SUBVOLUME ]]; then
	name=$(date +%Y-%m-%d_%H-%M-%S)
	# The clock can be wrong this early, so the name may be taken
	suffix=""
	while [[ -e $old_roots/$name$suffix ]]; do
		suffix=-$((${suffix#-} + 1))
	done
	mv "$top/$ROOT_SUBVOLUME" "$old_roots/$name$suffix"
fi
btrfs subvolume create "$top/$ROOT_SUBVOLUME"

if [[ $TRIAL != true ]]; then
	for old in "$old_roots"/*; do
		[[ -e $old ]] || continue
		# A leftover root only takes up space, so failing to delete it shouldn't
		# stop the boot. The next boot tries again.
		btrfs subvolume delete --recursive "$old" || echo "Couldn't delete $old" >&2
	done
fi
