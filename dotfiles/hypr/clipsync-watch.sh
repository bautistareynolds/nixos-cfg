#!/usr/bin/env bash
# Receives text the laptop sends with Ctrl+Alt+C and puts it on this PC's clipboard.
# Started once from hyprland.lua. Keeps an SSH session to the laptop open (only this PC ever
# connects; the laptop has no way into this PC) running a loop that streams each new file from
# the laptop's ~/.clipsync/outbox as one "<name> <base64>" line. This script deletes the file over
# SFTP once the text is on the clipboard. Reconnects if the laptop sleeps, reboots or leaves
# the network.
# Counterpart: clipsync-send.sh (PC -> laptop).
#
# Ways this used to break, and what handles each:
#  - laptop asleep when connecting: port 22 still accepts, SSH never answers -> ConnectTimeout
#    (also in ~/.ssh/config.d/laptop).
#  - connection or laptop frozen later: the laptop loop sends "ping" every 5 s; 20 s of silence
#    here kills ssh and reconnects.
#  - old laptop loop outliving its dead connection and eating text: it exits when a newer loop
#    takes over (watcher.pid), and it never deletes files itself, so the next connection
#    delivers them. (It can't tell that a write was lost: on Windows, writing to a dead
#    connection reports success. It can't wait for an "ok" either: ssh input never reaches it.)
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
function Send([string]$s) { try { [Console]::Out.WriteLine($s); [Console]::Out.Flush() } catch { exit } }
Send 'ready'
$sent = @{}   # sent on this connection; the PC deletes the file when it has the text
$beat = [Diagnostics.Stopwatch]::StartNew()
while ($true) {
    if ((Get-Content -Path $pidFile -ErrorAction SilentlyContinue) -ne "$PID") { exit }
    foreach ($f in @(Get-ChildItem -Path $out -Filter 'out-*.txt' | Sort-Object Name)) {
        if ($sent[$f.Name]) { continue }
        Send ($f.Name + ' ' + [Convert]::ToBase64String([IO.File]::ReadAllBytes($f.FullName)))
        $sent[$f.Name] = $true
        $beat.Restart()
    }
    if ($beat.Elapsed.TotalSeconds -ge 5) { Send 'ping'; $beat.Restart() }
    Start-Sleep -Milliseconds 300
}
PS
)
enc=$(printf '%s' "$remote" | iconv -f UTF-8 -t UTF-16LE | base64 -w0)
tmp=$(mktemp) || exit 1
trap 'rm -f "$tmp"' EXIT
outbox=/C:/Users/moon/.clipsync/outbox
declare -A got # files already put on the clipboard, in case deleting one failed and it comes again

# Stop when Hyprland is gone (3 failed checks in a row, so one slow hyprctl doesn't end it).
fails=0
hypr_alive() {
    if hyprctl version >/dev/null 2>&1; then fails=0; else ((++fails < 3)); fi
}

while hypr_alive; do
    exec {conn}< <(exec ssh -o BatchMode=yes -o ControlPath=none -o ConnectTimeout=20 \
        -o ServerAliveInterval=15 -o ServerAliveCountMax=3 \
        laptop "powershell -NoProfile -NonInteractive -EncodedCommand $enc" \
        </dev/null 2>/dev/null 9>&-)
    ssh_pid=$!
    silence=45 # connecting and starting PowerShell can be slow; after that expect the pings
    while IFS= read -r -t "$silence" -u "$conn" line; do
        silence=20
        line=${line%$'\r'}
        [[ $line == out-*' '* ]] || continue # ready, ping
        name=${line%% *}
        if [ -z "${got[$name]}" ]; then
            # decode, Windows -> Unix line endings (keeps a trailing newline if there is one)
            printf '%s' "${line#* }" | base64 -d 2>/dev/null | sed 's/\r$//' >"$tmp"
            # 9>&-: wl-copy stays in the background and must not keep holding the lock
            wl-copy <"$tmp" 9>&- || break # file stays: sent again after reconnecting
            got[$name]=1
            note "Received from laptop" "$(wc -m <"$tmp") characters"
        fi
        # in the background, so a slow delete doesn't hold up the next text
        timeout 30 sftp -q -o ControlPath=none -b - laptop >/dev/null 2>&1 9>&- <<<"rm $outbox/$name" &
    done
    exec {conn}<&-
    kill "$ssh_pid" 2>/dev/null
    wait "$ssh_pid" 2>/dev/null
    sleep 3 # laptop off/unreachable: try again shortly
done
