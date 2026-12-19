# Builds the bridge's config.yaml from its settings (see `prepare` in
# ./_module.nix). The bridge makes up a new value for each `generate`
# placeholder on every run, so this saves the first ones in
# generated-secrets.yaml and reuses them.
#
# Set by Nix:
#
#   DATA_DIR       the bridge's data folder
#   RUNTIME_DIR    where config.yaml goes
#   SETTINGS_FILE  the settings, as YAML
#   SUBSTITUTE     `true` to fill in `$VARIABLES` in the settings from the
#                  environment (i.e., from `environmentFile`)
#   EXE            the bridge
#   BEEPER         `true` when connecting to Beeper
#   BRIDGE_NAME    the bridge's name on Beeper
#   CARDDAV        `true` to set up CardDAV from the `carddav` credential

# Keep these out of envsubst's reach, and out of the bridge's environment
export -n DATA_DIR RUNTIME_DIR SETTINGS_FILE SUBSTITUTE EXE BEEPER BRIDGE_NAME CARDDAV

cd "$DATA_DIR"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

link() {
	local target=$1 link=$2
	if [[ -e $link && ! -L $link ]]; then
		echo "moving $link aside to $link.old" >&2
		rm -rf "$link.old"
		mv "$link" "$link.old"
	fi
	ln -sfn "$target" "$link"
}
link "$RUNTIME_DIR/config.yaml" config.yaml

if [[ $SUBSTITUTE == true ]]; then
	envsubst -i "$SETTINGS_FILE" -o "$tmp/settings.yaml"
else
	cp "$SETTINGS_FILE" "$tmp/settings.yaml"
fi

if [[ $BEEPER == true ]]; then
	if [[ ! -f beeper-config.yaml ]]; then
		"$EXE" bbctl config -o "$tmp/beeper.yaml" "$BRIDGE_NAME"
		install -m 600 "$tmp/beeper.yaml" beeper-config.yaml
	fi
	yq -y -s '.[0] * .[1]' beeper-config.yaml "$tmp/settings.yaml" >"$tmp/merged.yaml"
else
	"$EXE" -c "$tmp/example.yaml" -e >/dev/null
	# `*` keeps keys from both sides, so drop the example's placeholder entries
	# first
	yq -y -s '
		(
			.[0]
			| .bridge.permissions = {}
			| .double_puppet.servers = {}
			| .double_puppet.secrets = {}
		) * .[1]
	' "$tmp/example.yaml" "$tmp/settings.yaml" >"$tmp/merged.yaml"
fi

cp "$tmp/merged.yaml" "$tmp/generated.yaml"
if [[ $BEEPER != true ]] || grep -q ': generate$' "$tmp/merged.yaml"; then
	"$EXE" -c "$tmp/generated.yaml" -g -r "$tmp/registration.yaml" >/dev/null
fi

[[ -f generated-secrets.yaml ]] || echo '{}' >generated-secrets.yaml
yq -y -s '
	.[0] as $merged | .[1] as $generated | .[2] as $old
	| reduce ($merged | paths(type == "string" and . == "generate")) as $path
		($old; setpath($path; ($old | getpath($path)) // ($generated | getpath($path))))
' "$tmp/merged.yaml" "$tmp/generated.yaml" generated-secrets.yaml >"$tmp/secrets.yaml"
mv "$tmp/secrets.yaml" generated-secrets.yaml

yq -y -s '
	.[0] as $merged | .[1] as $secrets
	| reduce ($merged | paths(type == "string" and . == "generate")) as $path
		($merged; setpath($path; $secrets | getpath($path)))
' "$tmp/merged.yaml" generated-secrets.yaml >"$tmp/config.yaml"

if [[ $BEEPER != true ]]; then
	old=registration.yaml
	[[ -f $old ]] || old=$tmp/registration.yaml
	yq -y -s '
		.[0] + (.[1] | {as_token, hs_token, sender_localpart})
	' "$tmp/registration.yaml" "$old" >"$tmp/registration.new.yaml"
	install -m 640 "$tmp/registration.new.yaml" registration.yaml

	yq -y -s '
		.[1] as $registration
		| .[0]
		| .appservice.as_token = $registration.as_token
		| .appservice.hs_token = $registration.hs_token
	' "$tmp/config.yaml" registration.yaml >"$tmp/config.new.yaml"
	mv "$tmp/config.new.yaml" "$tmp/config.yaml"
fi

if [[ $CARDDAV == true ]]; then
	# The bridge encrypts the password with its own key in carddav.key, so this
	# has to happen on the host
	account=$CREDENTIALS_DIRECTORY/carddav
	mapfile -t flags < <(yq -r '
		to_entries[]
		| select((.key | IN("email", "url", "username", "password")) and (.value // "") != "")
		| "--\(.key)", (.value | tostring)
	' "$account")
	"$EXE" carddav-setup "${flags[@]}" >"$tmp/carddav.json"
	yq -y -s '
		.[1] as $account | .[2] as $encrypted
		| .[0] | .network.carddav += ($account | del(.password)) + $encrypted
	' "$tmp/config.yaml" "$account" "$tmp/carddav.json" >"$tmp/config.new.yaml"
	mv "$tmp/config.new.yaml" "$tmp/config.yaml"
fi
install -m 600 "$tmp/config.yaml" "$RUNTIME_DIR/config.yaml"
