# Copies Traefik's wildcard certificate for Pangolin (see pangolin-acme-sync in
# ./default.nix).
#
# Set by Nix:
#
#   TRAEFIK_ACME  Traefik's certificates file
#   ACME_COPY     Pangolin's copy
#   DOMAIN        the domain the wildcard certificate is for

if [[ ! -f $TRAEFIK_ACME ]]; then
	echo "Traefik has no certificates yet"
	exit 0
fi
install -d -m 700 -o pangolin -g fossorial "$(dirname "$ACME_COPY")"
tmp=$(mktemp "$ACME_COPY.XXXXXX")
trap 'rm -f "$tmp"' EXIT
# Fails if the file is mid-write; Traefik's next write to it triggers this
# again
if ! jq -e --arg main "$DOMAIN" --arg wildcard "*.$DOMAIN" '
	[.[].Certificates[]? | select(.domain.main == $main and ((.domain.sans // []) | index($wildcard)))]
	| first
	| if . == null then error("no wildcard certificate yet") else . end
	| {letsencrypt: {Certificates: [{domain: {main: $wildcard}, certificate, key}]}}
' "$TRAEFIK_ACME" >"$tmp"; then
	echo "No wildcard certificate in $TRAEFIK_ACME yet"
	exit 0
fi
chown pangolin:fossorial "$tmp"
mv "$tmp" "$ACME_COPY"
trap - EXIT
