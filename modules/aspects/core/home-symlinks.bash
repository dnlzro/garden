# Home Manager activation steps for core.home-symlinks (see its description):
#
#   home-symlinks prepare <old generation>
#     Creates the private files that don't exist yet.
#   home-symlinks link <old generation>
#     Links the private files into the flake checkout, and removes the old
#     generation's links that are no longer wanted.
#   home-symlinks check <new generation's home-files>
#     Fails on any dangling link in the new generation.
#
# `<old generation>` is empty on the first switch.
#
# Set by Nix:
#
#   FLAKE_DIR        this flake's checkout
#   CHECKOUTS        the paths in home.checkouts
#   WANTED_LINKS     each private link in the flake checkout, mapped to its
#                    private file
#   PRIVATE_INITIALS each private link, mapped to its private file's starting
#                    content
#   EXCLUDE_BLOCK    a file with the lines to put in .git/info/exclude
#   MANIFEST_NAME    the file in each generation that records its private
#                    links, as `link<TAB>target` lines
#   STORE_DIR        the Nix store

# Prints the checkout that `$1` is in, and succeeds, if that checkout isn't
# cloned yet
pendingCheckout() {
	local checkout
	for checkout in "${CHECKOUTS[@]}"; do
		if [[ ("$1" == "$checkout" || "$1" == "$checkout"/*) && ! -e "$checkout" ]]; then
			printf '%s\n' "$checkout"
			return 0
		fi
	done
	return 1
}

# Reads the private links the old generation made
readOwnedLinks() {
	local oldManifest="$1/$MANIFEST_NAME" link target
	declare -gA ownedLinks=()
	if [[ -n "$1" && -f "$oldManifest" ]]; then
		while IFS=$'\t' read -r link target; do
			ownedLinks["$link"]="$target"
		done <"$oldManifest"
	fi
}

isOwnedLink() {
	[[ -L "$1" && "$(readlink "$1")" == "${ownedLinks[$1]:-}" ]]
}

preparePrivateFiles() {
	local link target checkout errors=0
	readOwnedLinks "$1"

	for link in "${!WANTED_LINKS[@]}"; do
		target="${WANTED_LINKS[$link]}"

		if [[ -e "$link" || -L "$link" ]] && ! isOwnedLink "$link"; then
			errorEcho "preparePrivateFiles: $link already exists and isn't a private link, refusing to replace it"
			errors=1
			continue
		fi

		if checkout=$(pendingCheckout "$target"); then
			warnEcho "preparePrivateFiles: $checkout isn't cloned yet, so $target isn't created"
		elif [[ ! -e "$target" ]]; then
			noteEcho "Creating private file $target"
			run mkdir -p "$(dirname "$target")"
			run install -m 644 "${PRIVATE_INITIALS[$link]}" "$target"
		fi
	done

	if [[ $errors -ne 0 ]]; then
		exit 1
	fi
}

linkPrivateFiles() {
	local link target checkout exclude excludeTmp
	readOwnedLinks "$1"

	if checkout=$(pendingCheckout "$FLAKE_DIR"); then
		if [[ ${#WANTED_LINKS[@]} -gt 0 ]]; then
			warnEcho "linkPrivateFiles: $checkout isn't cloned yet, so its private links are made on the next switch"
		fi
		return
	fi

	# Remove the previous generation's links that are no longer wanted, or now
	# want a new target (e.g., after the private directory moved). isOwnedLink
	# skips any link changed by hand.
	for link in "${!ownedLinks[@]}"; do
		[[ "${WANTED_LINKS[$link]:-}" == "${ownedLinks[$link]}" ]] && continue
		if isOwnedLink "$link"; then
			verboseEcho "Removing old private link $link"
			run rm "$link"
		fi
	done

	# Ignore the links before creating them, so version control never
	# snapshots them
	if exclude="$(git -C "$FLAKE_DIR" rev-parse --path-format=absolute --git-path info/exclude 2>/dev/null)"; then
		excludeTmp="$(mktemp)"
		if [[ -f "$exclude" ]]; then
			sed '/^# BEGIN home-symlinks/,/^# END home-symlinks/d' "$exclude" >"$excludeTmp"
		fi
		cat "$EXCLUDE_BLOCK" >>"$excludeTmp"
		if ! cmp -s "$excludeTmp" "$exclude"; then
			run mkdir -p "$(dirname "$exclude")"
			run cp "$excludeTmp" "$exclude"
		fi
		rm "$excludeTmp"
	elif [[ ${#WANTED_LINKS[@]} -gt 0 ]]; then
		warnEcho "linkPrivateFiles: $FLAKE_DIR is not a Git repo, so private links won't be ignored"
	fi

	for link in "${!WANTED_LINKS[@]}"; do
		target="${WANTED_LINKS[$link]}"
		if [[ "$(readlink "$link" 2>/dev/null)" != "$target" ]]; then
			run mkdir -p "$(dirname "$link")"
			run ln -sfn "$target" "$link"
		fi
	done
}

checkSymlinkTargets() {
	local newGenFiles="$1" link target resolved checkout exitCode=0
	local -A pending=()

	while IFS= read -r -d "" link; do
		target="$(readlink "$link")"

		# mkOutOfStoreSymlink builds a store path that is _itself_ a symlink to
		# the real target, so we must resolve one extra level
		if [[ "$target" == "$STORE_DIR"/* && -L "$target" ]]; then
			resolved="$(readlink "$target")"
			case "$resolved" in
			# Store-internal symlinks are valid by closure, so only follow links
			# that point outside the store
			"$STORE_DIR"/*) ;;
			*) target="$resolved" ;;
			esac
		fi

		# -e follows symlinks, so this catches broken chains at any depth
		if [[ -e "$target" ]]; then
			continue
		fi
		if checkout=$(pendingCheckout "$target"); then
			pending["$checkout"]=1
			continue
		fi
		errorEcho "checkSymlinkTargets: dangling link ${link#"$newGenFiles"/} → $target"
		exitCode=1
	done < <(find "$newGenFiles" -type l -print0)

	for checkout in "${!pending[@]}"; do
		warnEcho "checkSymlinkTargets: $checkout isn't cloned yet, so links into it won't work until it is (see home.checkouts)"
	done

	exit "$exitCode"
}

case "${1:-}" in
prepare) preparePrivateFiles "${2:-}" ;;
link) linkPrivateFiles "${2:-}" ;;
check) checkSymlinkTargets "${2:-}" ;;
*)
	echo "usage: home-symlinks prepare|link <old generation> | check <home-files>" >&2
	exit 64
	;;
esac
