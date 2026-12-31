# Lock the screen, and sleep once there's been no activity for a while, unless
# it's told to --stay-awake. The timer only runs while the screen is locked.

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

# It starts with a picture of the screen. There's no time for that before sleeping.
export PICTURES=
if [[ ${1-} != --stay-awake ]]; then
	PICTURES=$state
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
