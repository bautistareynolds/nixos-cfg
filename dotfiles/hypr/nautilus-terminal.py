#!/usr/bin/env python3
# Ctrl+G: if Nautilus is focused, open Ghostty in the folder it's showing;
# in any other app, pass Ctrl+G through. (The Nautilus extension's own shortcut
# is broken on Nautilus 49+: Stunkymonkey/nautilus-open-any-terminal#277.)
import json
import os
import re
import subprocess
from urllib.parse import unquote


def run(*args):
    return subprocess.run(args, capture_output=True, text=True).stdout


win = json.loads(run("hyprctl", "activewindow", "-j") or "{}")
if win.get("class") != "org.gnome.Nautilus":
    run("hyprctl", "dispatch", 'hl.dsp.send_shortcut({ mods = "CTRL", key = "G" })')
    raise SystemExit

# Folders open in Nautilus (all windows/tabs); pick the one matching the
# focused window's title, which is the folder's name ("Home" for ~).
out = run("gdbus", "call", "--session", "--dest", "org.gnome.Nautilus",
          "--object-path", "/org/freedesktop/FileManager1",
          "--method", "org.freedesktop.DBus.Properties.Get",
          "org.freedesktop.FileManager1", "OpenLocations")
paths = [unquote(uri) for uri in re.findall(r"file://([^']*)", out)]
home = os.path.expanduser("~")
name = lambda p: "Home" if p == home else os.path.basename(p)
folder = next((p for p in paths if name(p) == win.get("title")), paths[0] if paths else home)

subprocess.Popen(["ghostty", "+new-window", f"--working-directory={folder}"])
