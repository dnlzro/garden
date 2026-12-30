# Change the brightness by a step, then show the new level in wob:
#
#   brightness-hud display|keyboard 5%-|5%+
device=$1
step=$2

# The display's lowest level, before it turns off
lowest=2

show() {
	local sock="${XDG_RUNTIME_DIR:-}/wob.sock"
	if [[ -p $sock ]]; then
		printf '%s\n' "$1" >"$sock" || true
	fi
}

# Turn the built-in display on or off, in Niri, Hyprland, or Sway
power_display() {
	if [[ -v NIRI_SOCKET ]]; then
		# Niri does this for every display at once
		niri msg action "power-$1-monitors"
	elif [[ -v HYPRLAND_INSTANCE_SIGNATURE ]]; then
		hyprctl --quiet dispatch "hl.dsp.dpms({ action = \"$1\", monitor = \"eDP-1\" })"
	else
		swaymsg --quiet output eDP-1 power "$1"
	fi
}

display_is_off() {
	if [[ -v NIRI_SOCKET ]]; then
		# The key press already turned it back on
		return 1
	elif [[ -v HYPRLAND_INSTANCE_SIGNATURE ]]; then
		hyprctl -j monitors | jq --exit-status 'any(.name == "eDP-1" and (.dpmsStatus | not))' >/dev/null
	else
		swaymsg --raw --type get_outputs | jq --exit-status 'any(.name == "eDP-1" and (.power | not))' >/dev/null
	fi
}

case "$device" in
display)
	change=(set "$step")

	# Stop if another press is still waking the display (see below)
	exec {lock}>"$XDG_RUNTIME_DIR/brightness-hud.lock"
	flock --shared --nonblock "$lock" || exit 0

	current=$(brightnessctl --class=backlight get)
	if [[ $step == *- ]]; then
		if ((current <= lowest)); then
			show 0
			power_display off
			exit
		fi
	elif ((current <= lowest)) && display_is_off; then
		# Just turn it back on, at the level it was. Sway freezes meanwhile, for
		# long enough that it misses the key's release and repeats it, so ignore
		# those repeats.
		flock "$lock"
		power_display on
		sleep 0.3
		change=(info)
	fi

	# The steps are smaller when it's dim, like on macOS. On the same curve, the
	# lowest level is one step above empty, and empty is off.
	#
	# The output is like `apple-panel-bl,backlight,46,12%,394`.
	level=$(
	brightnessctl --machine-readable --class=backlight -e4 -n"$lowest" "${change[@]}" |
		awk -F, -v lowest="$lowest" -v step="${step%\%*}" '{
				empty = (lowest / $5) ^ (1 / 4) - step / 100
				pct = int(((($3 / $5) ^ (1 / 4) - empty) / (1 - empty)) * 100 + 0.5)
				if (pct < 0) pct = 0
				if (pct > 100) pct = 100
				print pct
			}'
)
	show "$level"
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
	show "$level"
	;;
*)
	echo "usage: brightness-hud display|keyboard 5%-|5%+" >&2
	exit 1
	;;
esac
