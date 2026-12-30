# Prints the boot entry that systemd-boot goes back to when a new generation is
# out of tries. Fails if set-fallback-entry hasn't set one.
#
# Set by Nix:
#   BOOT  where the boot partition is mounted

entry=$(sed --quiet 's/^default \(nixos-[0-9a-f]*\.conf\)$/\1/p' "$BOOT/loader/loader.conf")
[[ -n $entry && -e $BOOT/loader/entries/$entry ]]
echo "$entry"
