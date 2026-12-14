usage() {
	cat <<EOF
Usage: provision-oracle-cloud [--identity <file>] [<host> [install-host options]]

Applies the OpenTofu configuration for every host on Oracle Cloud, after
showing you the plan. If that creates <host>'s VM, it then installs NixOS onto
it with install-host, which wipes it. A VM that already existed is never
reinstalled.

  <host>               The host to provision (one of: $HOST_NAMES)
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
install_args=()
while (($# > 0)); do
	case "$1" in
	--identity)
		(($# > 1)) || die "$1 needs a value"
		master=$2
		install_args+=(--identity "$2")
		shift 2
		;;
	-h | --help)
		usage
		exit 0
		;;
	*) break ;;
	esac
done

host=
if (($# > 0)); then
	host=$1
	shift
	[[ ", $HOST_NAMES, " == *", $host, "* ]] ||
		die "'$host' isn't on Oracle Cloud; pass one of: $HOST_NAMES"
fi

state_dir=$flake_root/pleasance/oracle-cloud
[[ -d "$flake_root/pleasance" ]] || die "pleasance isn't checked out at $flake_root/pleasance"
[[ -f "$flake_root/$API_KEY" ]] ||
	die "there's no API key yet; see modules/meta/oracle-cloud/default.nix to set one up"
mkdir -p "$state_dir"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

echo "Evaluating the configuration..." >&2
nix eval --json "$flake_root#terraform.oracle-cloud" >"$work/main.tf.json"

echo "Decrypting the API key..." >&2
api_key=$(age -d -i "$master" "$flake_root/$API_KEY")
fingerprint=$(printf '%s\n' "$api_key" | openssl pkey -pubout -outform DER | openssl md5 -c)
export TF_VAR_oci_private_key=$api_key
export TF_VAR_oci_fingerprint=${fingerprint##* }

tf() {
	tofu -chdir="$work" "$@"
}

tf init -input=false -backend-config="path=$state_dir/terraform.tfstate" >/dev/null

instance=oci_core_instance.$host
existed=false
if [[ -n "$host" ]] && tf state list | grep -qxF "$instance"; then
	existed=true
fi

tf apply

echo >&2
echo "NOTE: Commit and push the state in pleasance (oracle-cloud/terraform.tfstate)." >&2

[[ -n "$host" ]] || exit 0
unset TF_VAR_oci_private_key TF_VAR_oci_fingerprint

ip=$(tf output -json public_ips | jq -r --arg host "$host" '.[$host] // empty')
[[ -n "$ip" ]] || die "$host has no public IP; was its VM created?"

if [[ "$existed" == true ]]; then
	echo "$host's VM already existed (at $ip), so it wasn't reinstalled. To do that anyway:" >&2
	echo "  install-host $host root@$ip" >&2
	exit 0
fi

# Ubuntu takes a minute or two to boot
echo "Waiting for $host ($ip) to accept SSH..." >&2
ssh_opts=(-o BatchMode=yes -o ConnectTimeout=5 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR)
for ((i = 0; i < 60; i++)); do
	if ssh "${ssh_opts[@]}" "ubuntu@$ip" true 2>/dev/null; then
		break
	fi
	((i < 59)) || die "$host never accepted SSH; once it does, run: install-host $host ubuntu@$ip"
	sleep 5
done

install-host "${install_args[@]}" "$host" "ubuntu@$ip" "$@"
