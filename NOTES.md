# Notes

Known issues and things that were tried, so they don't get re-investigated from scratch.

## Nautilus: keyboard shortcut to open a terminal in the current folder

**Status:** no shortcut. Use **right-click on an empty spot → "Open in Ghostty"**.

**How the right-click entry works:** it's Ghostty's own Nautilus extension
(`share/nautilus-python/extensions/ghostty.py` in the ghostty package), loaded through
`nautilus-python` (`modules/nixos/hyprland.nix`). It runs
`ghostty --working-directory=<folder> --gtk-single-instance=false`, i.e. a separate
Ghostty process, so it opens a little slower than SUPER+Q (which reuses the background
instance, see `dotfiles/ghostty/config`). A plain second `ghostty` launch can't be used
for this: it hands off to the background instance, which ignores the new working
directory; `ghostty +new-window --working-directory=…` does pass it.

Previously `nautilus-open-any-terminal` provided a second, duplicate entry ("Open
Terminal Here", using `ghostty +new-window`); removed 2026-11-26 as redundant.

**What was tried for a shortcut (Ctrl+G), and failed:**

1. **nautilus-open-any-terminal's shortcut** (`keybindings` dconf key, default Ctrl+Alt+T).
   Broken on Nautilus 49+ (we have 50): its action is never registered with Nautilus
   (`gdbus call --session --dest org.gnome.Nautilus --object-path /org/gnome/Nautilus
   --method org.gtk.Actions.List` doesn't list `open_any_terminal`). Upstream:
   https://github.com/Stunkymonkey/nautilus-open-any-terminal/issues/277 (open as of
   2026-11). Worth retrying after Nautilus / the extension update.
2. **A Hyprland Ctrl+G bind running a script**: if Nautilus was focused, it read the
   current folder from Nautilus over D-Bus (`org.freedesktop.FileManager1`, property
   `OpenLocations`, matched against the window title) and ran
   `ghostty +new-window --working-directory=<folder>`; in other apps it forwarded Ctrl+G
   with `hl.dsp.send_shortcut`. The folder lookup and the Ghostty command each worked when
   run by hand, but pressing Ctrl+G in Nautilus did nothing, and the root cause wasn't
   found before it was removed. Things to check if retried: whether the bind fires at
   all (e.g. have it `notify-send` first), and whether the script gets the right
   environment (PATH / D-Bus) when started by Hyprland. The script is in git history
   (commit `42cc3e2`, `dotfiles/hypr/nautilus-terminal.py`).
