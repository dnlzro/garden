# Change the brightness by a step, then show the new level on screen:
#
#   brightness-hud display|keyboard 5%-|5%+
device=$1
step=$2

# The display's lowest level, before it turns off
lowest=2

show() {
	# The level has changed even if SwayOSD can't show it
	swayosd-client --custom-icon "$1" --custom-progress "$2" || true
}

case "$device" in
display)
	icon=display-brightness-symbolic

	if [[ $step == *- ]]; then
		if (($(brightnessctl --class=backlight get) <= lowest)); then
			show "$icon" 0
			swaymsg output eDP-1 power off
			exit
		fi
	else
		swaymsg output eDP-1 power on
	fi

	# The steps are smaller when it's dim, like on macOS. On the same curve, the
	# lowest level is one step above empty, and empty is off.
	#
	# The output is like `apple-panel-bl,backlight,46,12%,394`.
	level=$(
	brightnessctl --machine-readable --class=backlight -e4 -n"$lowest" set "$step" |
		awk -F, -v lowest="$lowest" -v step="${step%\%*}" '{
          empty = (lowest / $5) ^ (1 / 4) - step / 100
          print (($3 / $5) ^ (1 / 4) - empty) / (1 - empty)
        }'
)
	show "$icon" "$level"
	;;
keyboard)
	level=$(
		brightnessctl --machine-readable --device=kbd_backlight set "$step" |
			awk -F, '{ print $3 / $5 }'
	)
	show keyboard-brightness-medium-symbolic "$level"
	;;
*)
	echo "usage: brightness-hud display|keyboard 5%-|5%+" >&2
	exit 1
	;;
esac
