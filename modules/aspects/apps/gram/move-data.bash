# Home Manager activation step for apps.gram on macOS. Moves Gram's data out of
# `~/Library/Application Support/Gram`, so a link to its new place can take
# over.
#
# Set by Nix:
#
#   LIBRARY  where Gram keeps its data on macOS
#   DATA     where it's moved to

if [[ -d $LIBRARY && ! -L $LIBRARY ]]; then
	if [[ -e $DATA ]]; then
		errorEcho "moveGramData: both $LIBRARY and $DATA exist; merge them by hand, then remove $LIBRARY"
		exit 1
	fi
	noteEcho "Moving $LIBRARY to $DATA"
	run mkdir -p "$(dirname "$DATA")"
	run mv "$LIBRARY" "$DATA"
fi
run mkdir -p "$DATA"
