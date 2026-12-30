# Runs before NixOS installs its boot entries. NixOS makes entries for the
# profiles in system-profiles, so this links the last generation that worked
# there. This runs each time, since some deployment tools (e.g., comin) delete
# profiles they don't know from there.
#
# Set by Nix:
#   BOOT          where the boot partition is mounted
#   LAST_WORKING  the profile that holds the last generation that worked

# Set by systemd-boot. If they don't exist, these stay as patterns.
selected=(/sys/firmware/efi/efivars/LoaderEntrySelected-*)
counted=(/sys/firmware/efi/efivars/LoaderBootCountPath-*)

# boot-health hasn't run yet when this is first deployed. If the running
# generation was booted without a limited number of tries, assume it works.
if [[ ! -e $LAST_WORKING && -e /run/booted-system && -e ${selected[0]} && ! -e ${counted[0]} ]]; then
	booted=$(readlink -f /run/booted-system)
	if grep --quiet --fixed-strings "init=$booted/init " "$BOOT"/loader/entries/nixos-*.conf; then
		nix-env --profile "$LAST_WORKING" --set "$booted"
	fi
fi

[[ -e $LAST_WORKING ]] || exit 0

link=/nix/var/nix/profiles/system-profiles/last-working
mkdir -p "$(dirname "$link")"
rm -f "$link" "$link"-*-link
ln -s "$(readlink -f "$LAST_WORKING")" "$link-1-link"
ln -s "$(basename "$link-1-link")" "$link"
