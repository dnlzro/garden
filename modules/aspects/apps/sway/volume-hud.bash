# Change the audio volume or mute state, then show the new level:
#
#   volume-hud output 5%+|5%-|mute-toggle
#   volume-hud input mute-toggle
target=$1
action=$2

case "$target" in
output)
	node=@DEFAULT_AUDIO_SINK@
	kind=volume
	;;
input)
	node=@DEFAULT_AUDIO_SOURCE@
	kind=microphone
	;;
*)
	echo "usage: volume-hud output|input 5%+|5%-|mute-toggle" >&2
	exit 1
	;;
esac

case "$action" in
mute-toggle)
	wpctl set-mute "$node" toggle
	;;
*+ | *-)
	wpctl set-volume -l 1.0 "$node" "$action"
	;;
*)
	echo "usage: volume-hud output|input 5%+|5%-|mute-toggle" >&2
	exit 1
	;;
esac

read -r percent muted < <(
	wpctl get-volume "$node" |
		awk '{ print int($2 * 100 + 0.5), ($3 == "[MUTED]" ? "muted" : "") }'
)
show-level "$kind" "$percent" "$muted"
