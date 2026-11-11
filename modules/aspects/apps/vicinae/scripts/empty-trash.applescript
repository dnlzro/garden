# @vicinae.schemaVersion 1
# @vicinae.title Empty Trash
# @vicinae.description Empty the Trash and report how much space was freed.
# @vicinae.icon 🗑️
# @vicinae.mode silent
# @vicinae.exec ["/usr/bin/env", "osascript"]
# @vicinae.needsConfirmation true

set trashKb to do shell script "du -sk $HOME/.Trash 2>/dev/null | cut -f1"
set trashKb to trashKb as integer

if trashKb is 0 then
	return "Trash is already empty"
end if

tell application "Finder"
	empty trash
end tell

return "Emptied trash (" & formatSize(trashKb) & " freed)"

on formatSize(kb)
	if kb < 1024 then
		return (kb as text) & " KB"
	else if kb < 1048576 then
		return ((roundToTenth(kb / 1024)) as text) & " MB"
	else
		return ((roundToTenth(kb / 1048576)) as text) & " GB"
	end if
end formatSize

on roundToTenth(n)
	return (round (n * 10) rounding to nearest) / 10
end roundToTenth
