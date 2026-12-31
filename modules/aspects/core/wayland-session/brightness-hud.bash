# Change the brightness by a step, then show the new level:
#
#   brightness-hud display|keyboard 5%-|5%+
device=$1
step=$2

# The display's lowest level, before it turns off
lowest=2

case "$device" in
display)
	current=$(brightnessctl --class=backlight get)
	if [[ $step == *- ]] && ((current <= lowest)); then
		show-level brightness 0
		# This turns off every display. The next key press turns them back on.
		niri msg action power-off-monitors
		exit
	fi

	# The steps are smaller when it's dim, like on macOS. On the same curve, the
	# lowest level is one step above empty, and empty is off.
	#
	# The output is like `apple-panel-bl,backlight,46,12%,394`.
	level=$(
	brightnessctl --machine-readable --class=backlight -e4 -n"$lowest" set "$step" |
		awk -F, -v lowest="$lowest" -v step="${step%\%*}" '{
				empty = (lowest / $5) ^ (1 / 4) - step / 100
				pct = int(((($3 / $5) ^ (1 / 4) - empty) / (1 - empty)) * 100 + 0.5)
				if (pct < 0) pct = 0
				if (pct > 100) pct = 100
				print pct
			}'
)
	show-level brightness "$level"
	;;
keyboard)
	level=$(
	brightnessctl --machine-readable --device=kbd_backlight set "$step" |
		awk -F, '{
				pct = int(($3 / $5) * 100 + 0.5)
				if (pct < 0) pct = 0
				if (pct > 100) pct = 100
				print pct
			}'
)
	show-level keyboard "$level"
	;;
*)
	echo "usage: brightness-hud display|keyboard 5%-|5%+" >&2
	exit 1
	;;
esac
