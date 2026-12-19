# Fails activation if the host's agenix identity is missing, or isn't the one
# its public key belongs to (e.g., it was regenerated). Otherwise, agenix would
# skip every secret. See checkIdentity in ./agenix.nix.
#
# Set by Nix:
#
#   IDENTITY_PATH    where the host's identity is installed
#   EXPECTED_PUBKEY  the host's public key
#   HINT             an extra line for the error message, or empty

problem=""
if [[ ! -e $IDENTITY_PATH ]]; then
	problem="is missing"
elif ! actual=$(age-keygen -y "$IDENTITY_PATH" 2>/dev/null); then
	problem="isn't a valid age identity"
elif [[ $actual != "$EXPECTED_PUBKEY" ]]; then
	problem="doesn't match this host's public key"
fi

if [[ -n $problem ]]; then
	printf >&2 '\e[1;31merror: agenix identity %s %s, aborting activation\e[0m\n' \
		"$IDENTITY_PATH" "$problem"
	printf >&2 'Without it, none of the secrets on this host can be decrypted. To install\n'
	printf >&2 'it, see "Installing a host'\''s key" in the secrets.agenix description\n'
	printf >&2 '(modules/aspects/secrets/agenix.nix).\n'
	if [[ -n $HINT ]]; then
		printf >&2 '%s\n' "$HINT"
	fi
	exit 1
fi
