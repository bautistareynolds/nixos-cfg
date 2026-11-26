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
home/sun/default.nix           user apps + links dotfiles into ~/.config
dotfiles/                      plain config files, edited directly
  hypr/                        hyprland.lua (+ screenshot.sh)
  noctalia/                    desktop shell: bar, launcher, notifications, lock, wallpaper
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
| SUPER+V | clipboard history |
| Print / SHIFT+Print | region (screen freezes; Print again cancels) → clipboard / full screen → ~/Pictures/Screenshots |
| SUPER+1..0 (+SHIFT) | go to / move window to workspace |
| SUPER+M | exit Hyprland |
| Alt+Shift | switch keyboard layout (latam ↔ us) |

## Tools

- Wi-Fi, Bluetooth, audio, media, power: Noctalia's bar and control center
- Task manager: `mission-center` (GUI), `btop` (terminal)
- Fallbacks if the shell breaks: `bluetui` (bluetooth), `nmtui` (wifi), `btop`
- Terminal: Ctrl+C copies if text is selected (otherwise interrupts), Ctrl+V pastes
- Browsers: middle-click autoscroll in Chrome and Firefox (middle-click paste is off)

## Caps Lock "HEllo" fix

Stock XKB turns Caps Lock **off on key release**, so if the next letter goes down before
Caps comes up, it's still uppercase. libxkbcommon ≥ 1.11 added `unlockOnPress`; the
`custom:caps_unlock_on_press` option in `dotfiles/xkb/` turns it on, and `hyprland.lua`
enables it. Only works in the Hyprland session (not the TTY/login screen).
Check it loaded: `hyprctl devices` should list the option, and typing fast should give "Hello".

## Noctalia (the desktop shell)

Noctalia draws the bar (right side), launcher, notifications, clipboard history,
control center, lock screen and wallpaper. Two config files, same format:

- `dotfiles/noctalia/config.toml` → `~/.config/noctalia/`: **yours**, in git, edits apply live.
- `~/.local/state/noctalia/settings.toml`: written by Noctalia's Settings window and
  **overrides** config.toml. Use the GUI to experiment, then copy what you want to keep
  into config.toml (`noctalia msg config-get <path>` / `noctalia config export`)
  and delete it from settings.toml.

Local plugins (Luau) go in `~/.local/share/noctalia/plugins/<name>/`.
Docs: https://docs.noctalia.dev/noctalia/
