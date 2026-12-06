#!/usr/bin/env bash
# Windows-style region screenshot: freezes the screen, drag a region.
#   screenshot.sh        -> copied to the clipboard (Print)
#   screenshot.sh save   -> saved to ~/Pictures/Screenshots/<date>_<time>.png (SHIFT+Print)
# Pressing the key again (or Esc) while selecting cancels.

# Already selecting? Cancel that one instead of stacking a second.
pkill -x slurp && exit 0

# Freeze: hyprpicker draws a still of the current screen over everything.
hyprpicker -r -z &
picker=$!
trap 'kill $picker 2>/dev/null' EXIT
sleep 0.1 # let the frozen frame appear before selecting

geom=$(slurp -d) || exit 0 # empty / cancelled
sleep 0.05                 # let slurp's overlay disappear

if [ "$1" = save ]; then
  dir="$HOME/Pictures/Screenshots"
  mkdir -p "$dir"
  file="$dir/$(date +%F_%H-%M-%S).png"
  if grim -g "$geom" "$file"; then # captured while still frozen
    notify-send -a Screenshot -i "$file" "Screenshot saved" "$(basename "$file")" -t 2500
  else
    notify-send -a Screenshot -u critical "Screenshot failed" -t 4000
  fi
else
  grim -g "$geom" - | wl-copy # captured while still frozen
  notify-send -a Screenshot -i camera-photo "Screenshot copied" -t 2000
fi
