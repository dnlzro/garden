usage() {
	cat <<'EOF'
Usage: update [OPTIONS] [inputs [INPUT...] | pkgs [PKG...] [-- ARGS]]

Update the flake's inputs and its own packages, leaving the changes in the
working tree.

  update                      Update all (inputs, then packages)
  update inputs [INPUT...]    Update flake inputs (excl. git+file/path ones)
  update pkgs [PKG...]        Update packages with a passthru.updateScript
                              (ARGS after -- go to each update script)

Options:
  --commit      Unattended mode (git checkout must be clean): check each update
                with `nix flake check`, commit it if it passes, and drop it if
                not, without holding back the rest
  --push        Push the commits at the end (implies --commit)
  -h, --help    Show this help

Exit status:
  0 if everything applied
  1 on error
  2 if some updates failed or were dropped
EOF
}

die() {
	echo "update: $*" >&2
	exit 1
}

usage_error() {
	echo "update: $*" >&2
	echo "Try 'update --help'." >&2
	exit 64
}

## Arguments

scope=all
commit=0
push=0
names=()
extra=()
while [[ $# -gt 0 ]]; do
	case "$1" in
	--commit) commit=1 ;;
	--push) push=1 commit=1 ;;
	-h | --help)
		usage
		exit 0
		;;
	--)
		shift
		extra=("$@")
		break
		;;
	-*) usage_error "unknown option: $1" ;;
	*)
		if [[ $scope == all && ${#names[@]} -eq 0 ]]; then
			case "$1" in
			inputs | pkgs) scope=$1 ;;
			*) usage_error "unknown command: $1 (expected inputs or pkgs)" ;;
			esac
		else
			names+=("$1")
		fi
		;;
	esac
	shift
done
[[ ${#extra[@]} -eq 0 || $scope == pkgs ]] || usage_error "arguments after -- only go with 'update pkgs'"

root=$(git rev-parse --show-toplevel 2>/dev/null) || die "not inside a git repository"
cd "$root" || exit 1
[[ -f flake.nix ]] || die "no flake.nix at the repository root"

if [[ $commit -eq 1 ]]; then
	# Dropped updates are undone with `git reset --hard`, which would fight jj's
	# working-copy commit
	[[ ! -d .jj ]] || die "--commit resets the git tree, so it won't run in a jj repo; use a plain git clone"
	[[ -z $(git status --porcelain) ]] || die "--commit needs a clean working tree"
	# Fall back to a bot identity when none is configured, by git config or by
	# the environment (as the CI workflow does)
	git config user.name >/dev/null ||
		export GIT_AUTHOR_NAME="${GIT_AUTHOR_NAME:-update}" GIT_COMMITTER_NAME="${GIT_COMMITTER_NAME:-update}"
	git config user.email >/dev/null ||
		export GIT_AUTHOR_EMAIL="${GIT_AUTHOR_EMAIL:-update@localhost}" GIT_COMMITTER_EMAIL="${GIT_COMMITTER_EMAIL:-update@localhost}"
fi

tmp=$(mktemp -d)
# nix-update leaves ./result symlinks behind
trap 'rm -rf "$tmp"; rm -f result result-*' EXIT

applied=()
input_updates=()
dropped=()

contains() {
	local needle=$1
	shift
	[[ " $* " == *" $needle "* ]]
}

reset_tree() {
	git reset --quiet --hard HEAD
	git clean --quiet -fd
}

# Fingerprint of the working tree, to tell whether an update changed anything
tree_state() {
	{
		git diff HEAD
		git ls-files --others --exclude-standard
	} | cksum
}

# Stage everything (a git flake ignores untracked files) and run the checks
verify() {
	git add --all
	if nix flake check --keep-going >"$tmp/check.log" 2>&1; then
		return 0
	fi
	echo "   nix flake check failed:" >&2
	grep -E '^\s*error:' -A6 "$tmp/check.log" | head -40 | sed 's/^/   | /' >&2
	return 1
}

# flake-file's auto-follow derives flake.nix's `follows` from flake.lock, so a
# lock update can leave them stale (an input dropping or gaining a dependency)
# until flake.nix is regenerated, which relocks to match
has_write_flake() {
	local system
	system=$(nix eval --raw --impure --expr builtins.currentSystem)
	[[ $(nix eval --json ".#packages.$system" --apply 'p: p ? write-flake') == true ]]
}

sync_flake() {
	[[ $write_flake -eq 1 ]] || return 0
	if nix run .#write-flake >"$tmp/write-flake.log" 2>&1; then
		return 0
	fi
	echo "   write-flake failed:" >&2
	tail -20 "$tmp/write-flake.log" | sed 's/^/   | /' >&2
	return 1
}

commit_all() {
	git commit --quiet --message "$1" ${2:+--message "$2"}
}

## Flake inputs

# Every input, and the ones that can be fetched away from the machine that
# locked them (not local git+file or path inputs)
all_inputs() {
	jq -r '.nodes.root.inputs | to_entries[] | select(.value | type == "string") | .key' flake.lock | sort
}
remote_inputs() {
	jq -r '
		.nodes as $nodes
		| $nodes.root.inputs
		| to_entries[]
		| select(.value | type == "string")
		| ($nodes[.value].original // {}) as $o
		| select(($o.type == "path" or ($o.type == "git" and ($o.url // "" | startswith("file:")))) | not)
		| .key
	' flake.lock | sort
}

# Which inputs to update: the named ones (checked up front), or all remote ones
select_inputs() {
	mapfile -t remote < <(remote_inputs)
	if [[ ${#names[@]} -eq 0 ]]; then
		inputs=("${remote[@]}")
		return
	fi
	local -a all
	mapfile -t all < <(all_inputs)
	local name
	for name in "${names[@]}"; do
		contains "$name" "${all[@]}" || die "no flake input named $name"
		contains "$name" "${remote[@]}" || die "input $name is local to this machine; update it with nix flake update $name"
	done
	inputs=("${names[@]}")
}

# What `nix flake update` reported changing
lock_changes() {
	grep -E "^. Updated input|^ +('|→)" "$1" | sed -E 's/^. //' || true
}

# Root inputs whose locked revision differs between the lock file in $1 and the
# current one, so only the inputs that actually moved get reported
changed_inputs() {
	jq -rn --slurpfile old "$1" --slurpfile new flake.lock '
		def locked($lock; $name): ($lock.nodes[$lock.nodes.root.inputs[$name] // ""] // {}).locked;
		$new[0].nodes.root.inputs
		| to_entries[]
		| select(.value | type == "string")
		| .key
		| select(locked($old[0]; .) != locked($new[0]; .))
	' | sort
}

record_input_updates() {
	local -a changed
	mapfile -t changed < <(changed_inputs "$tmp/before.lock")
	input_updates+=("${changed[@]}")
}

update_inputs() {
	echo ">> flake inputs: ${inputs[*]}"
	cp flake.lock "$tmp/before.lock"

	if ! nix flake update "${inputs[@]}" 2> >(tee "$tmp/update.log" >&2); then
		dropped+=("flake inputs: \`nix flake update\` failed")
		[[ $commit -eq 1 ]] && reset_tree
		return
	fi
	if git diff --quiet flake.lock; then
		echo "   already up to date"
		return
	fi
	if [[ $commit -eq 0 ]]; then
		sync_flake || dropped+=("flake.nix: \`write-flake\` failed after updating inputs; run it by hand")
		record_input_updates
		return
	fi
	if sync_flake && verify; then
		local subject="update flake inputs"
		[[ ${#inputs[@]} -eq 1 ]] && subject="update flake input ${inputs[0]}"
		commit_all "$subject" "$(lock_changes "$tmp/update.log")"
		record_input_updates
		return
	fi
	[[ ${#inputs[@]} -gt 1 ]] || {
		dropped+=("flake input \`${inputs[0]}\`: fails \`nix flake check\`")
		reset_tree
		return
	}

	# Something in the bulk update breaks the flake; find out what, one input
	# at a time (nixpkgs first, since most others follow it). Inputs that only
	# work when updated together get dropped here; bump those by hand.
	echo "   bulk update failed; retrying one input at a time"
	reset_tree
	local -a ordered=()
	contains nixpkgs "${inputs[@]}" && ordered+=(nixpkgs)
	local input
	for input in "${inputs[@]}"; do
		[[ $input == nixpkgs ]] || ordered+=("$input")
	done

	for input in "${ordered[@]}"; do
		if ! nix flake update "$input" 2>"$tmp/update.log"; then
			dropped+=("flake input \`$input\`: \`nix flake update\` failed")
			reset_tree
			continue
		fi
		git diff --quiet flake.lock && continue
		echo ">> flake input $input"
		if sync_flake && verify; then
			commit_all "update flake input $input" "$(lock_changes "$tmp/update.log")"
			input_updates+=("$input")
		else
			dropped+=("flake input \`$input\`: fails \`nix flake check\`")
			reset_tree
		fi
	done
}

## Packages

# Find the flake's updatable packages and build their update scripts
discover_packages() {
	echo ">> finding packages to update"
	local system expr
	system=$(nix eval --raw --impure --expr builtins.currentSystem)
	expr="import $UPDATE_DISCOVER { flakeRef = \"git+file://$root\"; system = \"$system\"; }"
	nix eval --json --impure --expr "($expr).packages" >"$tmp/packages.json" ||
		die "couldn't evaluate the flake's packages"
	scripts=$(nix build --no-link --print-out-paths --impure --expr "($expr).scripts") ||
		die "couldn't build the packages' update scripts"
	mapfile -t packages < <(jq -r 'keys[]' "$tmp/packages.json")

	local name
	for name in "${names[@]}"; do
		contains "$name" "${packages[@]}" || die "no local package named $name with an update script"
	done
}

pkg() {
	jq -r --arg n "$1" ".[\$n].$2" "$tmp/packages.json"
}

update_package() {
	local name=$1
	echo ">> $name"

	local before old
	before=$(tree_state)
	old=$(pkg "$name" version)
	if ! env \
		UPDATE_NIX_ATTR_PATH="$(pkg "$name" attr)" \
		UPDATE_NIX_NAME="$(pkg "$name" name)" \
		UPDATE_NIX_PNAME="$(pkg "$name" pname)" \
		UPDATE_NIX_OLD_VERSION="$old" \
		"$scripts/$name" "${extra[@]}"; then
		dropped+=("\`$name\`: update script failed")
		[[ $commit -eq 1 ]] && reset_tree
		return
	fi

	if [[ $(tree_state) == "$before" ]]; then
		echo "   already up to date ($old)"
		return
	fi

	local new change
	new=$(nix eval --raw ".#$(pkg "$name" attr).version" 2>/dev/null || echo "?")
	change="$old -> $new"
	[[ $old == "$new" ]] && change="refresh hashes ($new)"
	if [[ $commit -eq 0 ]]; then
		applied+=("$name: $change")
	elif verify; then
		commit_all "$name: $change"
		applied+=("$name: $change")
	else
		dropped+=("$name: $change fails \`nix flake check\`")
		reset_tree
	fi
}

update_packages() {
	local name
	if [[ ${#names[@]} -gt 0 ]]; then
		for name in "${names[@]}"; do update_package "$name"; done
	else
		for name in "${packages[@]}"; do update_package "$name"; done
	fi
}

## Main

# Check every name before doing any work
[[ $scope != pkgs ]] || discover_packages
[[ $scope != inputs ]] || select_inputs
[[ $scope != all ]] || select_inputs
write_flake=0
[[ $scope == pkgs ]] || ! has_write_flake || write_flake=1

if [[ $commit -eq 1 ]]; then
	echo ">> checking the starting point"
	verify || die "nix flake check fails before any update; fix that first"
	git reset --quiet
fi

[[ $scope == pkgs ]] || update_inputs
if [[ $scope != inputs ]]; then
	# After an input update, find packages again against the new lock
	[[ $scope == all ]] && discover_packages
	update_packages
fi

if [[ $push -eq 1 && (${#applied[@]} -gt 0 || ${#input_updates[@]} -gt 0) ]]; then
	echo ">> pushing"
	# Someone may have pushed while this ran; replay on top of them once
	git push --quiet || { git pull --quiet --rebase && git push --quiet; } || die "push failed"
fi

{
	echo
	echo "## Updates"
	echo
	if [[ ${#applied[@]} -eq 0 && ${#input_updates[@]} -eq 0 ]]; then
		echo "Nothing applied."
	else
		if [[ ${#input_updates[@]} -gt 0 ]]; then
			echo "- flake inputs"
			printf -- '  - %s\n' "${input_updates[@]}"
		fi
		if [[ ${#applied[@]} -gt 0 ]]; then
			printf -- '- %s\n' "${applied[@]}"
		fi
	fi
	if [[ ${#dropped[@]} -gt 0 ]]; then
		echo
		echo "### Dropped"
		echo
		printf -- '- %s\n' "${dropped[@]}"
	fi
} | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"

[[ ${#dropped[@]} -eq 0 ]] || exit 2
