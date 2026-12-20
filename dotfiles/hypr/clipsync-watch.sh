#!/usr/bin/env bash
# Receives text the laptop sends with Ctrl+Alt+C and puts it on this PC's clipboard.
# Started once from hyprland.lua. Keeps an SSH session to the laptop open (only this PC ever
# connects; the laptop has no way into this PC) running a loop that streams each new file from
# the laptop's ~/.clipsync/outbox as one base64 line, then deletes it. Reconnects if the laptop
# sleeps, reboots or leaves the network. Counterpart: clipsync-send.sh (PC -> laptop).
#
# Ways this used to break, and what handles each:
#  - laptop asleep when connecting: port 22 still accepts, SSH never answers -> ConnectTimeout
#    (also in ~/.ssh/config.d/laptop).
#  - connection or laptop frozen later: the laptop loop sends "ping" every 10 s; 45 s of silence
#    here kills ssh and reconnects.
#  - old laptop loop outliving its dead connection and eating text: it exits when a newer loop
#    takes over (watcher.pid), and when a write fails it exits *without* deleting the file, so
#    the next connection delivers it.
#  - two copies of this script (Hyprland restarted): flock below; a new copy waits for the old.
note() { notify-send -a "Clipboard bridge" "$@"; }

exec 9>"${XDG_RUNTIME_DIR:-/tmp}/clipsync-watch.lock"
flock 9

remote=$(cat <<'PS'
$ProgressPreference = 'SilentlyContinue'
$out = Join-Path $env:USERPROFILE '.clipsync\outbox'
New-Item -ItemType Directory -Force -Path $out | Out-Null
$pidFile = Join-Path $env:USERPROFILE '.clipsync\watcher.pid'
Set-Content -Path $pidFile -Value $PID
# A failed write means the PC is gone: exit, and leave any file for the next connection.
function Send([string]$s) { try { [Console]::Out.WriteLine($s); [Console]::Out.Flush() } catch { exit } }
Send 'ready'
$beat = [Diagnostics.Stopwatch]::StartNew()
while ($true) {
    if ((Get-Content -Path $pidFile -ErrorAction SilentlyContinue) -ne "$PID") { exit }
    foreach ($f in @(Get-ChildItem -Path $out -Filter 'out-*.txt' | Sort-Object Name)) {
        Send ([Convert]::ToBase64String([IO.File]::ReadAllBytes($f.FullName)))
        Remove-Item -LiteralPath $f.FullName -Force -ErrorAction SilentlyContinue
        $beat.Restart()
    }
    if ($beat.Elapsed.TotalSeconds -ge 10) { Send 'ping'; $beat.Restart() }
    Start-Sleep -Milliseconds 300
}
PS
)
enc=$(printf '%s' "$remote" | iconv -f UTF-8 -t UTF-16LE | base64 -w0)
tmp=$(mktemp) || exit 1
trap 'rm -f "$tmp"' EXIT

# Stop when Hyprland is gone (3 failed checks in a row, so one slow hyprctl doesn't end it).
fails=0
hypr_alive() {
    if hyprctl version >/dev/null 2>&1; then fails=0; else ((++fails < 3)); fi
}

while hypr_alive; do
    exec {conn}< <(exec ssh -o BatchMode=yes -o ControlPath=none -o ConnectTimeout=20 \
        -o ServerAliveInterval=15 -o ServerAliveCountMax=3 \
        laptop "powershell -NoProfile -NonInteractive -EncodedCommand $enc" 2>/dev/null 9>&-)
    ssh_pid=$!
    while IFS= read -r -t 45 -u "$conn" line; do
        line=${line%$'\r'}
        case "$line" in
            '' | ready | ping) continue ;;
        esac
        # decode, Windows -> Unix line endings (keeps a trailing newline if there is one)
        printf '%s' "$line" | base64 -d 2>/dev/null | sed 's/\r$//' >"$tmp" || continue
        wl-copy <"$tmp"
        note "Received from laptop" "$(wc -m <"$tmp") characters"
    done
    exec {conn}<&-
    kill "$ssh_pid" 2>/dev/null
    wait "$ssh_pid" 2>/dev/null
    sleep 10 # laptop off/unreachable: try again shortly
done
