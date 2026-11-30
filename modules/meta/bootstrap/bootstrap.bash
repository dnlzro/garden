# Sets up a freshly installed host from this flake; see default.nix.

usage() {
	cat <<EOF
Usage: bootstrap [-i <file>] <host>

Run this as root, on the host itself, once its OS is installed. It installs the
host's agenix identity, then switches to its configuration.

  <host>                 The host to set up (one of: $HOST_NAMES)
  -i, --identity <file>  Master identity to decrypt with (default: the FIDO2
                         key; pass the backup key to recover)
EOF
}

die() {
	printf '\e[1;31merror:\e[0m %s\n' "$1" >&2
	exit 1
}

step() {
	printf '\n\e[1m==> %s\e[0m\n' "$1" >&2
}

host="" identity=()
while (($# > 0)); do
	case "$1" in
	-i | --identity)
		(($# > 1)) || die "$1 needs a value"
		identity=(--identity "$2")
		shift 2
		;;
	-h | --help)
		usage
		exit 0
		;;
	-*)
		usage >&2
		exit 1
		;;
	*)
		[[ -z "$host" ]] || die "only one host can be set up at a time"
		host=$1
		shift
		;;
	esac
done
[[ -n "$host" ]] || {
	usage >&2
	exit 1
}

((EUID == 0)) || die "run this as root (e.g., with sudo)"

selectHost "$host"
for user in "${users[@]}"; do
	id -u "$user" &>/dev/null ||
		die "there's no user named $user; create it first, so you can still sign in after switching"
done

step "Installing $host's agenix identity"
FLAKE_ROOT=$FLAKE agenix-install-identity "${identity[@]}" "$host"

read -ra private_inputs <<<"$PRIVATE_INPUTS"
if ((${#private_inputs[@]} > 0)); then
	step "Switching to $host, without ${private_inputs[*]}"
	stubs=()
	for input in "${private_inputs[@]}"; do
		stubs+=(--override-input "$input" path:/var/empty)
	done
	"$rebuild" switch --flake "$FLAKE#$host" --no-write-lock-file "${stubs[@]}"
fi

step "Switching to $host"
"$rebuild" switch --flake "$FLAKE#$host"

printf '\n%s is on its own configuration now. Its users'\'' checkouts are cloned when they sign in.\n' "$host" >&2
