# Handles idle timeouts from `swayidle` (see ./_lock.nix):
#
#   idle-action battery|ac dim|off|lock
#   idle-action resume
#
# Skips timeouts while the screen is already locked, or while "Keep awake" is
# turned on in Niri's sidebar (`$XDG_RUNTIME_DIR/stay-awake` is flocked).

state=${XDG_RUNTIME_DIR:?}
stay_awake=$state/stay-awake
locked=$state/lock-screen/locked
dimmed=$state/idle-dimmed

# The display's lowest level, matching brightness-hud.bash
lowest=2

on_battery() {
	local has_battery=0 ps
	for ps in /sys/class/power_supply/*; do
		[ -r "$ps/type" ] || continue
		case $(<"$ps/type") in
		Battery)
			has_battery=1
			;;
		Mains | USB*)
			if [ -r "$ps/online" ] && [ "$(<"$ps/online")" = "1" ]; then
				return 1
			fi
			;;
		esac
	done
	((has_battery))
}

restore_brightness() {
	if [ -e "$dimmed" ]; then
		rm -f "$dimmed"
		brightnessctl --class=backlight --restore >/dev/null 2>&1 || true
	fi
}

if [ "${1-}" = "resume" ]; then
	restore_brightness
	exit 0
fi

power=${1:?usage: idle-action battery|ac dim|off|lock | resume}
action=${2:?usage: idle-action battery|ac dim|off|lock | resume}

# Skip if "Keep awake" is held or the screen is already locked
if ! flock -n "$stay_awake" true; then
	exit 0
fi
if [ -e "$locked" ]; then
	exit 0
fi

case "$power" in
battery)
	on_battery || exit 0
	;;
ac)
	on_battery && exit 0
	;;
*)
	echo "idle-action: unknown power source: $power" >&2
	exit 1
	;;
esac

case "$action" in
dim)
	[ ! -e "$dimmed" ] || exit 0
	max=$(brightnessctl --class=backlight max 2>/dev/null) || exit 0
	cur=$(brightnessctl --class=backlight get 2>/dev/null) || exit 0
	target=$((max / 5))
	((target >= lowest)) || target=$lowest
	if ((cur > target)); then
		brightnessctl --class=backlight --save >/dev/null
		brightnessctl --class=backlight set "$target" >/dev/null
		: >"$dimmed"
	fi
	;;
off)
	niri msg action power-off-monitors
	;;
lock)
	restore_brightness
	lock-screen &
	for _ in $(seq 40); do
		[ ! -e "$locked" ] || break
		sleep 0.1
	done
	niri msg action power-off-monitors
	;;
*)
	echo "idle-action: unknown action: $action" >&2
	exit 1
	;;
esac
