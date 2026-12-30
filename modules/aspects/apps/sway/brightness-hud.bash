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

# Turn the built-in display on or off, in Hyprland or Sway
power_display() {
	if [[ -v HYPRLAND_INSTANCE_SIGNATURE ]]; then
		hyprctl --quiet dispatch "hl.dsp.dpms({ action = \"$1\", monitor = \"eDP-1\" })"
	else
		swaymsg --quiet output eDP-1 power "$1"
	fi
}

display_is_off() {
	if [[ -v HYPRLAND_INSTANCE_SIGNATURE ]]; then
		hyprctl -j monitors | jq 'map({ name, on: .dpmsStatus })'
	else
		swaymsg --raw --type get_outputs | jq 'map({ name, on: .power })'
	fi | jq --exit-status 'any(.name == "eDP-1" and (.on | not))' >/dev/null
}

case "$device" in
display)
	icon=display-brightness-symbolic
	change=(set "$step")

	# Stop if another press is still waking the display (see below)
	exec {lock}>"$XDG_RUNTIME_DIR/brightness-hud.lock"
	flock --shared --nonblock "$lock" || exit 0

	if [[ $step == *- ]]; then
		if (($(brightnessctl --class=backlight get) <= lowest)); then
			show "$icon" 0
			power_display off
			exit
		fi
	elif display_is_off; then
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
