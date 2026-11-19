# nix-update leaves ./result symlinks in the working directory; at exit, clean
# up anything created
trap 'rm -f result result-*' EXIT

targets=()
extra=()

while [[ $# -gt 0 ]]; do
	case "$1" in
	--)
		shift
		extra=("$@")
		break
		;;
	-h | --help)
		echo "Usage: update-pkgs [PACKAGE...] [-- nix-update args]"
		exit 0
		;;
	*)
		targets+=("$1")
		shift
		;;
	esac
done

all_mode=0
if [[ ${#targets[@]} -eq 0 ]]; then
	all_mode=1
	system=$(nix eval --raw --impure --expr builtins.currentSystem)
	# Only packages with passthru.updateScript are updatable
	mapfile -t targets < <(
	# shellcheck disable=SC2016 # ${n} is Nix code, not shell
	nix eval ".#packages.$system" --apply 'pkgs: builtins.filter (n: (pkgs.${n}.passthru.updateScript or null) != null) (builtins.attrNames pkgs)' --json | jq -r '.[]'
)
fi

# nix-update builds the updateScript via `import <nixpkgs>`. When there is no
# NIX_PATH entry, point it at this flake's locked nixpkgs.
if ! nix-instantiate --find-file nixpkgs &>/dev/null; then
	NIX_PATH="nixpkgs=$(nix flake archive --json | jq -r .inputs.nixpkgs.path)"
	export NIX_PATH
fi

# -u runs each package's passthru.updateScript
args=(--flake -u)
[[ ${#extra[@]} -gt 0 ]] && args+=("${extra[@]}")

rc=0
for pkg in "${targets[@]}"; do
	echo ">> $pkg: updating"
	if ! nix-update "${args[@]}" "$pkg"; then
		echo "   $pkg: no update applied (not updatable or already current)"
		[[ $all_mode -eq 0 ]] && rc=1
	fi
done

exit $rc
