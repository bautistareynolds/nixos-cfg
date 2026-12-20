#!/usr/bin/env bash
# Keeps an SSH tunnel to the Windows laptop open, so its dsh web (which only listens on the
# laptop's own 127.0.0.1:3080) is reachable here at http://127.0.0.1:3080, same address as on
# the laptop, so the token link and browser login carry over.
# Started once from hyprland.lua. Only listens on this PC's loopback. Recovers by itself from:
#  - laptop sleeping/rebooting or wifi dropping: ServerAlive drops a dead connection in ~30 s.
#  - laptop asleep while connecting (port 22 accepts, SSH never answers): ConnectTimeout.
#  - port 3080 taken (e.g. a tunnel started by hand): ExitOnForwardFailure, retried every 5 s,
#    so this one takes over as soon as the other goes away.
#  - two copies (Hyprland restarted): flock; a new copy waits for the old one to exit.
# ControlPath=none: never ride (or get stuck in) the shared ssh connection used for quick
# commands; ControlMaster=no is not enough, it still reuses an existing one.
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/laptop-tunnel.lock"
flock 9

# Stop when Hyprland is gone (3 failed checks in a row, so one slow hyprctl doesn't end it).
fails=0
hypr_alive() {
    if hyprctl version >/dev/null 2>&1; then fails=0; else ((++fails < 3)); fi
}

while hypr_alive; do
    ssh -N -o BatchMode=yes -o ControlPath=none -o ConnectTimeout=20 -o ExitOnForwardFailure=yes \
        -o ServerAliveInterval=10 -o ServerAliveCountMax=3 \
        -L 127.0.0.1:3080:127.0.0.1:3080 \
        laptop </dev/null >/dev/null 2>&1 9>&-
    sleep 5
done
