#!/usr/bin/env bash
# Windows-style region screenshot: freezes the screen, drag a region, it goes to
# the clipboard. Pressing Print again (or Esc) while selecting cancels.

# Already selecting? Cancel that one instead of stacking a second.
pkill -x slurp && exit 0

# Freeze: hyprpicker draws a still of the current screen over everything.
hyprpicker -r -z &
picker=$!
trap 'kill $picker 2>/dev/null' EXIT
sleep 0.1 # let the frozen frame appear before selecting

geom=$(slurp -d) || exit 0 # empty / cancelled
sleep 0.05                 # let slurp's overlay disappear
grim -g "$geom" - | wl-copy # captured while still frozen
notify-send -a Screenshot -i camera-photo "Screenshot copied" -t 2000
