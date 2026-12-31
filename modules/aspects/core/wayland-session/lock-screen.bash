# Lock the screen, and sleep once there's been no activity for a while. The
# timer only runs while the screen is locked.
swayidle -w timeout "$SLEEP_AFTER_SECONDS" 'systemctl suspend' &
idle=$!
trap 'kill "$idle"' EXIT

hyprlock --config "$HYPRLOCK_CONFIG"
