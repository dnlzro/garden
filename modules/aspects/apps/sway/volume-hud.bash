# Change the audio volume or mute state, then show the new level in wob:
#
#   volume-hud output 5%+|5%-|mute-toggle
#   volume-hud input mute-toggle
target=$1
action=$2

case "$target" in
output) node=@DEFAULT_AUDIO_SINK@ ;;
input) node=@DEFAULT_AUDIO_SOURCE@ ;;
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

sock="${XDG_RUNTIME_DIR:-}/wob.sock"
if [[ -p $sock ]]; then
	wpctl get-volume "$node" |
		awk '{
			pct = int($2 * 100 + 0.5)
			if ($3 == "[MUTED]")
				print pct, "muted"
			else
				print pct
		}' >"$sock" || true
fi
