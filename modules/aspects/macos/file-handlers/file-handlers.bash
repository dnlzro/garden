# Home Manager activation step for macos.file-handlers. Makes each app the
# default for the types and schemes listed after it, with dutix. Takes one group
# of `dutix set` arguments per app, each group starting with `--`:
#
#   file-handlers -- <app> --extensions md,json --utis public.plain-text \
#                 -- <app> --schemes https
#
# Then prints a summary of what changed. On a dry run, it prints the dutix
# commands instead.
#
# Set by Nix:
#
#   SUMMARY  a jq program that summarizes dutix's reports (./summary.jq)

reports=""

setApp() {
	local report
	# dutix prints its JSON report on stdout and its warnings on stderr, so
	# only the report is collected.
	if report=$(run dutix --output json set "$@" --prune-others --yes); then
		reports+="$report"$'\n'
	else
		warnEcho "file-handlers: dutix failed for $1"
	fi
}

group=()
for arg in "$@" --; do
	if [[ $arg == -- ]]; then
		if [[ ${#group[@]} -gt 0 ]]; then
			setApp "${group[@]}"
		fi
		group=()
	else
		group+=("$arg")
	fi
done

if [[ -v DRY_RUN ]]; then
	printf '%s' "$reports"
elif [[ -n $reports ]]; then
	if lines=$(jq -rs -f "$SUMMARY" <<<"$reports"); then
		{
			IFS= read -r line && [[ -n $line ]] && echo "$line"
			while IFS= read -r line; do warnEcho "$line"; done
		} <<<"$lines"
	else
		warnEcho "file-handlers: could not summarize the dutix reports"
	fi
fi
