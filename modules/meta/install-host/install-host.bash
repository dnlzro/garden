usage() {
	cat <<EOF
Usage: install-host [--identity <file>] <host> <destination> [nixos-anywhere options]

Installs a NixOS host onto a machine over SSH, with nixos-anywhere, along with
its agenix identity. This wipes the machine's disks. First, it writes the
machine's hardware report to the host's directory (to only do that, pass
'--phases kexec').

  <host>               The host to install (one of: $HOST_NAMES)
  <destination>        Where to install it, over SSH (e.g. root@sapling.local)
  --identity <file>    Master identity to decrypt with (default: the FIDO2
                       key; pass the backup key to recover)
EOF
}

die() {
	printf '\e[1;31merror:\e[0m %s\n' "$1" >&2
	exit 1
}

flake_root=${PRJ_ROOT:-}
[[ -n "$flake_root" ]] || die "run this from the devshell"

master=$flake_root/$MASTER_IDENTITY
while (($# > 0)); do
	case "$1" in
	--identity)
		(($# > 1)) || die "$1 needs a value"
		master=$2
		shift 2
		;;
	-h | --help)
		usage
		exit 0
		;;
	*) break ;;
	esac
done
(($# >= 2)) || {
	usage >&2
	exit 1
}
host=$1 destination=$2
shift 2

selectHost "$host"
[[ -f "$secret" && -f "$pub" ]] ||
	die "$host has no identity yet; create it with 'agenix generate', then 'agenix rekey'"

echo "Decrypting $host's identity..." >&2
key=$(age -d -i "$master" "$secret")
[[ "$(printf '%s\n' "$key" | age-keygen -y)" == "$(<"$pub")" ]] ||
	die "the decrypted identity doesn't match $pub; were they generated together?"

# nixos-anywhere copies this directory's contents onto the new disk, modes
# included, so only the identity (and its directory) are private
files=$(mktemp -d)
trap 'rm -rf "$files"' EXIT
identity=$files$IDENTITY_PATH
(
	umask 022
	mkdir -p "$(dirname "$identity")"
)
chmod 700 "$(dirname "$identity")"
(
	umask 077
	printf '%s\n' "$key" >"$identity"
)

# Build here, so a host that can't be built (e.g., one without a disko layout)
# fails before anything is wiped. nixos-anywhere writes the hardware report
# first, and adds it to Git, so the build includes it.
nixos-anywhere \
	--flake "$flake_root#$host" \
	--extra-files "$files" \
	--build-on local \
	--generate-hardware-config nixos-facter "$facter" \
	"$@" \
	--target-host "$destination"
