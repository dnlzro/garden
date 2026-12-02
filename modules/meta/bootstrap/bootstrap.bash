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

# Decrypts the host's agenix identity with a master key, checks it against the
# host's public key, then installs it (see "Installing a host's key" in the
# secrets.agenix description). Does nothing if the right one is already there.
installIdentity() {
	local dest=/etc/agenix/identity key

	[[ -f "$secret" && -f "$pub" ]] ||
		die "$host has no identity yet; create it with 'agenix generate', then 'agenix rekey'"

	if [[ -f "$dest" && "$(age-keygen -y "$dest" 2>/dev/null)" == "$(<"$pub")" ]]; then
		echo "It's already installed at $dest." >&2
		return
	fi

	key=$(age -d -i "$master" "$secret")
	[[ "$(printf '%s\n' "$key" | age-keygen -y)" == "$(<"$pub")" ]] ||
		die "the decrypted identity doesn't match $pub; were they generated together?"

	# Write to a private `.new` file, and only move it into place if that worked
	(
		umask 077
		mkdir -p "$(dirname "$dest")"
		printf '%s\n' "$key" >"$dest.new"
		mv "$dest.new" "$dest"
	)
	echo "Installed it at $dest." >&2

	# On macOS, agenix runs as a launchd daemon, which a switch only restarts if
	# its config changed. Restart it, so a replaced identity is used right away.
	if [[ "$(uname)" == Darwin ]] && launchctl print system/org.nixos.activate-agenix &>/dev/null; then
		launchctl kickstart -k system/org.nixos.activate-agenix
	fi
}

host="" master=$FLAKE/.secrets/pub/fido2prf.pub
while (($# > 0)); do
	case "$1" in
	-i | --identity)
		(($# > 1)) || die "$1 needs a value"
		master=$2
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
installIdentity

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
