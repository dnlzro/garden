# Home Manager activation step for apps.obsidian. Links each shared file into
# every vault's `.obsidian` folder, unless the vault has its own copy.
#
# Set by Nix:
#
#   VAULTS_DIR  the folder that holds the vaults
#   SHARED_DIR  the folder that holds the shared files
#   SHARED      the shared files' names

shopt -s nullglob
for config in "$VAULTS_DIR"/*/.obsidian; do
	[[ -d "$config" ]] || continue
	for name in "${SHARED[@]}"; do
		link="$config/$name"
		target="$SHARED_DIR/$name"

		[[ "$(readlink "$link" 2>/dev/null)" == "$target" ]] && continue

		if [[ -e "$link" && ! -L "$link" ]]; then
			warnEcho "Not linking $link: it already exists. Move it aside to use the shared $name."
			continue
		fi

		verboseEcho "Linking $link"
		run ln -sfn "$target" "$link"
	done
done
