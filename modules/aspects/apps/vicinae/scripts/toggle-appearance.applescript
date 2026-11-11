# @vicinae.schemaVersion 1
# @vicinae.title Toggle Appearance
# @vicinae.description Toggle system appearance between light and dark mode.
# @vicinae.icon 💡
# @vicinae.mode silent
# @vicinae.exec ["/usr/bin/env", "osascript"]

tell application "System Events"
	tell appearance preferences
		set dark mode to not dark mode
		if dark mode then
			return "☾  Switched to dark mode"
		else
			return "☀  Switched to light mode"
		end if
	end tell
end tell
