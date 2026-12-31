# Lock the screen, and sleep once there's been no activity for a while, unless
# it's told to --stay-awake. The timer only runs while the screen is locked.

state=$XDG_RUNTIME_DIR/lock-screen
mkdir -p "$state"

# Do nothing if it's already locked
exec {only}>"$state/lock"
flock --nonblock "$only" || exit 0

# Exists once the screen is covered
export LOCKED=$state/locked
rm -f "$LOCKED"

idle=
trap 'rm -f "$LOCKED"; [[ -z $idle ]] || kill "$idle"' EXIT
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
done

touch "$LOCKED"
hyprlock --config "$HYPRLOCK_CONFIG" {only}>&-
