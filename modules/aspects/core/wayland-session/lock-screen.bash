# Lock the screen, and sleep once there's been no activity for a while, unless
# it's told to --stay-awake. The timer only runs while the screen is locked.
#
# With --held, it's for a button that's also the Touch ID sensor, and that's still
# pressed. The sensor stays off until something creates `released` in the folder
# below. Otherwise, the press would also unlock it.

state=$XDG_RUNTIME_DIR/lock-screen
mkdir -p "$state"

# Exists once the screen is covered
export LOCKED=$state/locked

# Do nothing if it's already locked, but it might be unlocking right now
exec {only}>"$state/lock"
until flock --timeout 0.1 "$only"; do
	[[ ! -e $LOCKED ]] || exit 0
done
rm -f "$LOCKED"

export HELD=
if [[ ${1-} == --held ]]; then
	HELD=$state/released
	rm -f "$HELD"
fi

# It starts with a picture of the screen, taken while the rest loads. The lock on
# `camera` lasts until it's done. There's no time for this before sleeping.
export PICTURES=
if [[ ${1-} != --stay-awake ]]; then
	PICTURES=$state
	exec {camera}>"$state/camera"
	flock "$camera"
	(
		niri msg --json outputs | jq --raw-output 'keys[]' | while read -r output; do
			grim -t ppm -o "$output" "$state/$output.ppm" &
		done
		wait
	) {only}>&- &
	exec {camera}>&-
fi

idle=
trap 'rm -f "$LOCKED" "$state"/*.ppm; [[ -z $idle ]] || kill "$idle"' EXIT
if [[ ${1-} != --stay-awake ]]; then
	swayidle -w timeout "$SLEEP_AFTER_SECONDS" 'systemctl suspend' {only}>&- &
	idle=$!
fi

# If the lock screen crashes, the compositor keeps everything hidden, but there's
# nothing to type a password into until another one starts
for _ in 1 2 3; do
	COLOR_SCHEME=$(dconf read /org/gnome/desktop/interface/color-scheme || true)
	export COLOR_SCHEME
	status=0
	quickshell --path "$SCREEN" {only}>&- || status=$?
	if ((status == UNLOCKED)); then
		exit
	fi
	echo "The lock screen stopped without unlocking (status $status)" >&2
	sleep 0.2
	# By now, it would only be a picture of a locked screen
	PICTURES=
done

touch "$LOCKED"
hyprlock --config "$HYPRLOCK_CONFIG" {only}>&-
