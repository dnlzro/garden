# Runs whenever NixOS installs its boot entries. NixOS's loader.conf names the
# new generation as `preferred`, and `nixos-*` as the `default` for when that one
# is out of tries. This makes the default the last generation that worked.
#
# NOTE: Find that generation's entry by its store path, not its file name. The
# name is a hash that covers the date the generation was last touched, which Nix's
# nightly optimising changes.
#
# Set by Nix:
#   BOOT          where the boot partition is mounted
#   INSTALLED     a file that says this has run since the last boot
#   LAST_WORKING  the profile that holds the last generation that worked

entries_for() {
	grep --files-with-matches --fixed-strings "init=$1/init " "$BOOT"/loader/entries/nixos-*.conf || true
}

touch "$INSTALLED"

if [[ ! -e $LAST_WORKING ]]; then
	echo "no generation is known to work yet, so there's none to go back to" >&2
	exit 0
fi

fallback=''
while read -r path; do
	[[ -n $path ]] || continue
	# If NixOS just wrote this entry again, its name limits its tries (e.g.,
	# nixos-abc+2.conf). It's known to work, so remove the limit.
	untried=${path%%+*}
	untried=${untried%.conf}.conf
	[[ $path == "$untried" ]] || mv "$path" "$untried"
	fallback=$(basename "$untried")
done <<<"$(entries_for "$(readlink -f "$LAST_WORKING")")"

if [[ -z $fallback ]]; then
	echo "the last generation that worked has no boot entry" >&2
	exit 1
fi

sed "s/^default nixos-\*$/default $fallback/" "$BOOT/loader/loader.conf" >"$BOOT/loader/loader.conf.new"
sync "$BOOT/loader/loader.conf.new"
mv "$BOOT/loader/loader.conf.new" "$BOOT/loader/loader.conf"
sync --file-system "$BOOT"
