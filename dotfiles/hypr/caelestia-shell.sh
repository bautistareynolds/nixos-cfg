#!/usr/bin/env bash
# Runs Caelestia's shell (Quickshell) and brings it back if it dies, so a crash
# can't leave the session stuck on Hyprland's "lockscreen app died" screen.
# Started once from hyprland.lua. Needs misc.allow_session_lock_restore there,
# otherwise Hyprland refuses a new locker after the old one died.
#
# - The session was locked when it died: the new shell locks again.
# - It keeps dying right after start: falls back to hyprlock (if locked) and stops.
# - Clean exit (status 0): stops, so quitting the shell on purpose sticks.
# - Logs of every run that crashed: ~/.local/state/caelestia-shell/crashes/
#
# Manual recovery from a tty if all of this fails (Ctrl+Alt+F3, log in):
#   export XDG_RUNTIME_DIR=/run/user/$(id -u) WAYLAND_DISPLAY=wayland-1
#   export HYPRLAND_INSTANCE_SIGNATURE=$(ls $XDG_RUNTIME_DIR/hypr/)
#   hyprlock -c /run/current-system/sw/share/hypr/hyprlock.conf &   # or: caelestia-shell -d; caelestia shell lock lock
# then Ctrl+Alt+F1 (or F2) back to Hyprland and unlock.

state="${XDG_STATE_HOME:-$HOME/.local/state}/caelestia-shell"
qsdir="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/quickshell/by-id"
mkdir -p "$state/crashes"

quick_deaths=0
while true; do
    hyprctl -j locked >/dev/null 2>&1 || exit 0 # Hyprland itself is gone

    started=$(date +%s)
    caelestia-shell >"$state/current.log" 2>&1 &
    pid=$!

    # Re-lock if the previous instance died with the session locked.
    if [ "${relock:-0}" = 1 ]; then
        for _ in $(seq 30); do
            caelestia-shell ipc --pid "$pid" call lock lock >/dev/null 2>&1 && break
            sleep 0.5
        done
        relock=0
    fi

    wait "$pid"
    status=$?
    [ "$status" = 0 ] && exit 0

    # Keep the evidence: stdout plus Quickshell's own log/crash report of this instance.
    crash="$state/crashes/$(date +%F_%H-%M-%S)-status$status"
    mkdir -p "$crash"
    cp "$state/current.log" "$crash/"
    for dir in "$qsdir"/*/; do
        [ "$(stat -c %Y "$dir")" -ge "$started" ] && cp -r "$dir" "$crash/" 2>/dev/null
    done
    ls -1dt "$state/crashes"/*/ | tail -n +21 | xargs -r rm -rf # keep the last 20

    if hyprctl -j locked 2>/dev/null | grep -q '"locked": true'; then
        relock=1
    fi

    if [ $(($(date +%s) - started)) -lt 30 ]; then
        quick_deaths=$((quick_deaths + 1))
    else
        quick_deaths=0
    fi
    if [ "$quick_deaths" -ge 3 ]; then
        notify-send -u critical "Caelestia shell keeps crashing" "Logs: $state/crashes" 2>/dev/null
        if [ "$relock" = 1 ]; then
            conf=~/.config/hypr/hyprlock.conf # no own config: use the one hyprlock ships
            [ -f "$conf" ] || conf="$(dirname "$(readlink -f "$(command -v hyprlock)")")/../share/hypr/hyprlock.conf"
            exec hyprlock -c "$conf"
        fi
        exit 1
    fi
    [ "$relock" = 1 ] || sleep 1 # locked: Hyprland shows its red screen until we're back
done
