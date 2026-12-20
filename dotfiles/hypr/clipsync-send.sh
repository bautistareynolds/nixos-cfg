#!/usr/bin/env bash
# Sends this PC's clipboard text to the laptop's clipboard (bound to SUPER+SHIFT+C in hyprland.lua).
# Drops the text into the laptop's ~/.clipsync/inbox over SFTP; the agent running in the laptop's
# desktop session (scheduled task "clipsync") puts it on the clipboard.
# Counterpart: clipsync-watch.sh (laptop -> PC). Notifications show only the length, never the text.
inbox=/C:/Users/moon/.clipsync/inbox
note() { notify-send -a "Clipboard bridge" "$@"; }

tmp=$(mktemp) || exit 1
trap 'rm -f "$tmp"' EXIT
if ! wl-paste --no-newline --type text >"$tmp" 2>/dev/null || [ ! -s "$tmp" ]; then
    note "Nothing to send" "The clipboard has no text."
    exit 1
fi
chars=$(wc -m <"$tmp")
name="in-$(date +%s%N)" # unique, so two quick sends can't overwrite each other's upload

# timeout: never hang on a laptop that's asleep (ConnectTimeout in ~/.ssh/config.d/laptop covers
# a new connection; this also covers a shared connection that went stale a moment ago).
if timeout 45 sftp -q -b - laptop >/dev/null 2>&1 <<EOF
put $tmp $inbox/$name.part
rename $inbox/$name.part $inbox/$name.txt
EOF
then
    note "Sent to laptop" "$chars characters"
else
    note -u critical "Send to laptop failed" "Is the laptop on and awake (ssh laptop)?"
    exit 1
fi
