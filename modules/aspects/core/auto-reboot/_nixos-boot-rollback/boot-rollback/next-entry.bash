# Prints the path of the boot entry that's set to boot next. Fails if it can't
# find one.
#
# Set by Nix:
#   BOOT  where the boot partition is mounted

id=$(sed --quiet 's/^preferred \(nixos-[0-9a-f]*\)\.conf$/\1/p' "$BOOT/loader/loader.conf")
# The number of tries left can be in the name (e.g., nixos-abc+2.conf)
for path in "$BOOT/loader/entries/$id.conf" "$BOOT/loader/entries/$id"+*.conf; do
	if [[ -n $id && -e $path ]]; then
		echo "$path"
		exit 0
	fi
done
echo "couldn't find what's set to boot next" >&2
exit 1
