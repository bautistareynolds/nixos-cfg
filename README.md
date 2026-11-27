# nixos-cfg

NixOS 26.05 + Hyprland 0.55, flake + Home Manager.

## Layout

```
flake.nix                      inputs (nixpkgs 26.05, home-manager) + the one host
hosts/nixos-desktop/           machine-specific: hostname, GPU, hardware-configuration.nix
modules/nixos/                 system modules, one concern per file
  core.nix                     boot, nix settings, locale, network, user
  audio.nix                    pipewire
  bluetooth.nix                bluez (+ controller pairing fix)
  hyprland.nix                 hyprland, regreet login, polkit, portals, fonts
  browsers.nix                 Chrome policy (hides the autoscroll flag warning)
  vpn.nix                      Mullvad VPN (daemon + app) and systemd-resolved
home/sun/default.nix           user apps + links dotfiles into ~/.config
pkgs/                          local packages (eigenwallet)
NOTES.md                       known issues + what was tried
dotfiles/                      plain config files, edited directly
  hypr/                        hyprland.lua (+ screenshot.sh)
  caelestia/                   desktop shell settings (shell.json; Nexus writes here too)
  ghostty/                     terminal
  wallpapers/
  xkb/                         custom keyboard option (caps lock fix)
```

**Rule of thumb:** *what is installed* → Nix. *How it looks/behaves* → `dotfiles/`.
Dotfiles are symlinked out of the repo (`mkOutOfStoreSymlink`), so editing them takes
effect immediately (no rebuild), and git still tracks every change.

The repo must live at `~/nixos-cfg` for those links to resolve.

## Install

1. Boot the USB (F8 on ASUS boards for the boot menu). Disable Secure Boot in BIOS if it won't boot.
2. In the graphical installer:
   - Keyboard: Latin American. Timezone: Buenos Aires.
   - User **sun**, hostname **nixos-desktop**.
   - Desktop: **No desktop** (Hyprland comes from this config).
   - Allow unfree software: yes.
   - Partitions: **Erase disk** on the 1 TB Kingston NVMe (Windows goes away here).
     Swap: **No swap**. Filesystem: **ext4**. Swap is an 8 GB file set in `hosts/nixos-desktop/default.nix`.
3. Reboot, log in on the text console as `sun`, then:

```sh
nix-shell -p git
git clone https://github.com/bautistareynolds/nixos-cfg ~/nixos-cfg
cp /etc/nixos/hardware-configuration.nix ~/nixos-cfg/hosts/nixos-desktop/
cd ~/nixos-cfg
git add -A          # flakes only see files git knows about!
sudo env NIX_CONFIG="experimental-features = nix-command flakes" \
  nixos-rebuild switch --flake ~/nixos-cfg#nixos-desktop
reboot
```

You land on a graphical login (ReGreet) that starts Hyprland.

## Day to day

```sh
cd ~/nixos-cfg
nrs                                                  # apply nix changes (alias for nixos-rebuild switch)
nix flake update && sudo nixos-rebuild switch --flake .#nixos-desktop   # update everything
nix fmt                                              # format .nix files
git add -A && git commit -m "..."                    # commit after every working change
```

Broke something? Pick an older generation in the boot menu, or
`sudo nixos-rebuild switch --rollback`.

## Keybinds (SUPER = Windows key)

| Keys | Action |
| --- | --- |
| SUPER (tap) | launcher (also SUPER+R) |
| SUPER+Q / E | terminal (ghostty) / file manager (nautilus) |
| SUPER+C | close window |
| SUPER+F / SUPER+SHIFT+F | maximize / real fullscreen |
| SUPER+T | float |
| ALT+Tab | next window |
| SUPER+L | lock |
| SUPER+S / SUPER+SHIFT+S | show/hide scratchpad (Spotify lives there) / move window to it |
| SUPER+V | clipboard history |
| Print / SHIFT+Print | region (screen freezes; Print again cancels) → clipboard / full screen → ~/Pictures/Screenshots |
| SUPER+1..0 (+SHIFT) | go to / move window to workspace |
| SUPER+ALT+left/right | move current workspace to the other monitor |
| SUPER+M | exit Hyprland |
| Alt+Shift | switch keyboard layout (latam ↔ us) |

## Tools

- Wi-Fi, Bluetooth, audio, media, power: Caelestia's bar and its settings app (Nexus)
- Task manager: `mission-center` (GUI), `btop` (terminal)
- Fallbacks if the shell breaks: `bluetui` (bluetooth), `nmtui` (wifi), `btop`
- Terminal: Ctrl+C copies if text is selected (otherwise interrupts), Ctrl+V pastes,
  Ctrl+Delete / Ctrl+Backspace delete a word
- Nautilus: Ctrl+Alt+N = new file (asks for a name; scripts in `dotfiles/nautilus/scripts`),
  right-click > "Open in Ghostty" = terminal in the current folder
- Browsers: middle-click autoscroll in Chrome and Firefox (middle-click paste is off)

## Caps Lock "HEllo" fix

Stock XKB turns Caps Lock **off on key release**, so if the next letter goes down before
Caps comes up, it's still uppercase. libxkbcommon ≥ 1.11 added `unlockOnPress`; the
`custom:caps_unlock_on_press` option in `dotfiles/xkb/` turns it on, and `hyprland.lua`
enables it. Only works in the Hyprland session (not the TTY/login screen).
Check it loaded: `hyprctl devices` should list the option, and typing fast should give "Hello".

## Caelestia (the desktop shell)

[Caelestia](https://github.com/caelestia-dots/shell) draws the bar (left), launcher,
notifications, dashboard, lock screen, idle lock/screen-off and wallpaper. It also
generates a colour scheme from the wallpaper and applies it to other apps.

- **Settings:** `dotfiles/caelestia/shell.json` → `~/.config/caelestia/`, in git, applies
  live. The Nexus settings app writes the same file, so GUI changes show up in `git diff`.
  Optional `cli.json` next to it controls the theming (e.g. `{"theme": {"enableHtop": false}}`).
- **Wallpaper:** tap SUPER, type `>wallpaper `, pick one. The list comes from
  `~/Pictures/Wallpapers` (not in git). Or `caelestia wallpaper -f <image>`. After a fresh
  install, set it once; the choice is stored in `~/.local/state/caelestia`.
  `dotfiles/wallpapers/` only holds the login screen's wallpaper.
- **What it writes outside the repo**, regenerated on every wallpaper change, safe to delete:
  `~/.config/gtk-{3,4}.0/gtk.css`, `qtengine/`, `fuzzel/`, `btop/`, `htop/`, `nvtop/`,
  `cava/`, `zed/themes/`, and dconf gtk-theme / icon-theme / color-scheme.
- **Inside the repo** it writes only `dotfiles/hypr/scheme/current.lua` (gitignored);
  `hyprland.lua` reads it for the window border colours.
- Clipboard history (SUPER+V) is `caelestia clipboard` = cliphist + fuzzel.
