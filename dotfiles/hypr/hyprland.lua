-- Hyprland 0.55+ config (Lua). The desktop shell (bar, launcher, notifications,
-- lock screen, wallpaper, theming) is Caelestia: see ~/nixos-cfg/dotfiles/caelestia.
-- Wiki: https://wiki.hypr.land/Configuring/Start/
-- Edits apply live on save; no nixos-rebuild needed (this file is symlinked from ~/nixos-cfg/dotfiles).

---- MONITORS ----
-- Run `hyprctl monitors all` to see names/modes.
-- Main: Gigabyte G27Q. Explicit mode on purpose: "preferred" picks 60 Hz, and
-- "highrr" picks 1080p@143.98 over 1440p@143.97 (non-native = blurry).
hl.monitor({ output = "DP-3", mode = "2560x1440@143.97", position = "0x0", scale = 1 })
-- Second: Philips 243V5 (1080p), to the right.
hl.monitor({ output = "HDMI-A-1", mode = "preferred", position = "2560x0", scale = 1 })
-- Anything else plugged in.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

---- PROGRAMS ----
local terminal    = "ghostty"
local fileManager = "nautilus --new-window"
local menu        = "caelestia shell drawers toggle launcher"
local taskManager = "missioncenter"

---- AUTOSTART ----
hl.on("hyprland.start", function()
    hl.exec_cmd("/run/current-system/sw/libexec/hyprpolkitagent")
    hl.exec_cmd("~/.config/hypr/caelestia-shell.sh") -- restarts the shell if it crashes, see there
    hl.exec_cmd("ghostty --initial-window=false") -- background instance: terminals open instantly
    hl.exec_cmd("wl-paste --type text --watch cliphist store") -- clipboard history (SUPER+V)
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("~/.config/hypr/clipsync-watch.sh") -- receives text the laptop sends (Ctrl+Alt+C there)
    hl.exec_cmd("~/.config/hypr/laptop-tunnel.sh") -- laptop's dsh web at http://127.0.0.1:3080, auto-reconnects
    hl.exec_cmd("spotify") -- lands on the scratchpad (SUPER+S), see window rules
end)

---- ENVIRONMENT ----
hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("QS_ICON_THEME", "Papirus-Dark") -- icons in Caelestia's own windows (file picker, lock screen)
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

---- LOOK AND FEEL ----
hl.config({
    general = {
        gaps_in     = 6,
        gaps_out    = 12,
        border_size = 1,
        col = {
            -- overridden below with Caelestia's wallpaper colours when available
            active_border   = "rgba(ffffff40)",
            inactive_border = "rgba(ffffff14)",
        },
        layout = "dwindle",
    },
    decoration = {
        rounding = 12,
        shadow = {
            enabled      = true,
            range        = 24,
            render_power = 3,
            color        = "rgba(00000066)",
        },
        blur = {
            enabled  = true,
            size     = 8,
            passes   = 3,
            noise    = 0.02,
            vibrancy = 0.2,
        },
    },
    -- Hyprland 0.57 turns on wide gamut when a fullscreen window carries HDR
    -- metadata (YouTube, mpv). DP-3 is 8-bit, so that meant a modeset (black
    -- screen for ~1s), a "not in 10-bit mode" warning and dim colors.
    render = { cm_auto_hdr = 0 },
    animations = { enabled = true },
    dwindle = { preserve_split = true },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
        middle_click_paste      = false, -- middle click = autoscroll in browsers
        -- Lets a new locker take over when the lock screen (Caelestia) dies,
        -- instead of a permanent "lockscreen app died" screen.
        allow_session_lock_restore = true,
    },
})

-- Smooth, slightly springy motion (roughly macOS's ease-out).
hl.curve("easeOut", { type = "bezier", points = { { 0.16, 1 }, { 0.3, 1 } } })
hl.curve("spring",  { type = "bezier", points = { { 0.34, 1.3 }, { 0.64, 1 } } })
hl.animation({ leaf = "windowsIn",  enabled = true, speed = 4, bezier = "spring",  style = "popin 85%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3, bezier = "easeOut", style = "popin 85%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4, bezier = "easeOut" })
hl.animation({ leaf = "fade",       enabled = true, speed = 3, bezier = "easeOut" })
hl.animation({ leaf = "layers",     enabled = true, speed = 3, bezier = "easeOut", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 5, bezier = "easeOut", style = "slide" })

-- Screenshot overlays appear/disappear instantly (a fade would end up in the capture).
hl.layer_rule({ match = { namespace = "^(selection|hyprpicker)$" }, no_anim = true })

-- Window borders follow the wallpaper: Caelestia writes its palette to
-- hypr/scheme/current.lua (gitignored) whenever the wallpaper/scheme changes.
local ok, scheme = pcall(dofile, os.getenv("HOME") .. "/.config/hypr/scheme/current.lua")
if ok and type(scheme) == "table" and scheme.primary then
    hl.config({
        general = {
            col = {
                active_border   = "rgba(" .. scheme.primary .. "cc)",
                inactive_border = "rgba(" .. scheme.outlineVariant .. "66)",
            },
        },
    })
end

---- INPUT ----
hl.config({
    input = {
        kb_layout    = "latam,us",
        -- grp:alt_space_toggle  -> Alt+Space switches layout
        -- custom:caps_unlock_on_press -> Caps Lock turns off on press (fixes "HEllo"); see ~/nixos-cfg/dotfiles/xkb
        kb_options   = "grp:alt_space_toggle,custom:caps_unlock_on_press",
        follow_mouse = 1,
        numlock_by_default = true,
        sensitivity  = 0,
    },
})

---- KEYBINDINGS ----
local mod = "SUPER"

hl.bind(mod .. " + Q", hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + C", hl.dsp.window.close())
hl.bind(mod .. " + E", hl.dsp.exec_cmd(fileManager))
hl.bind(mod .. " + R", hl.dsp.exec_cmd(menu))
-- Tap SUPER alone = launcher (fires on release, only if no other key was pressed)
hl.bind(mod .. " + SUPER_L", hl.dsp.exec_cmd(menu), { release = true })
hl.bind(mod .. " + A", hl.dsp.window.float({ action = "toggle" }))
-- SUPER+F maximizes (keeps browser URL bars visible); SUPER+SHIFT+F is true fullscreen.
-- mode = "maximized" instead of mode = 1: the numeric form is broken in 0.55.
hl.bind(mod .. " + F",         hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(mod .. " + P", hl.dsp.window.pseudo())
hl.bind(mod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + L", hl.dsp.exec_cmd("caelestia shell lock lock"))
hl.bind(mod .. " + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))

-- Clipboard history
hl.bind(mod .. " + V", hl.dsp.exec_cmd("caelestia clipboard"))
-- Send clipboard text to the Windows laptop (Ctrl+Alt+C on the laptop sends the other way)
hl.bind(mod .. " + SHIFT + C", hl.dsp.exec_cmd("~/.config/hypr/clipsync-send.sh"))

-- Emoji/glyph picker (like Win+.): the pick goes to the clipboard, paste it
hl.bind(mod .. " + period", hl.dsp.exec_cmd("caelestia emoji -p"))

-- Alt+Tab: next window, raised to the top (so floating windows come forward too)
hl.bind("ALT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top" }))
end)

-- Windows-style stacking over a maximized window (SUPER+F), e.g. a video plus a
-- floating notes window (SUPER+A): Hyprland already shows a floating window on
-- top while it's focused; this sends it back behind once the maximized window
-- is focused again (Alt+Tab, click, anything). Pinned windows stay on top.
hl.on("window.active", function(w)
    if not w or w.floating or not w.workspace then return end
    local fs = w.workspace.fullscreen_window
    if not fs or fs.address ~= w.address then return end
    for _, other in ipairs(w.workspace:get_windows()) do
        if other.floating and not other.pinned then
            hl.dispatch(hl.dsp.window.alter_zorder({ mode = "bottom", window = other }))
        end
    end
end)

-- Screenshots: Print = region to clipboard, SHIFT+Print = region saved to ~/Pictures/Screenshots
hl.bind("Print", hl.dsp.exec_cmd("~/.config/hypr/screenshot.sh")) -- freezes screen; Print again cancels
hl.bind("SHIFT + Print", hl.dsp.exec_cmd("~/.config/hypr/screenshot.sh save")) -- same region select, saved to file

-- Focus with arrows
hl.bind(mod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- Move the current workspace (with its windows) to the monitor on the left/right
hl.bind(mod .. " + ALT + left",  hl.dsp.workspace.move({ monitor = "l" }))
hl.bind(mod .. " + ALT + right", hl.dsp.workspace.move({ monitor = "r" }))

-- Workspaces 1-10, SHIFT moves the window there
for i = 1, 10 do
    local key = i % 10
    hl.bind(mod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Scratchpad
hl.bind(mod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Mouse: scroll workspaces, drag to move/resize
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mod .. " + mouse:272",  hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273",  hl.dsp.window.resize(), { mouse = true })

-- Media keys
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",        hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl -p spotify,%any next"),       { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl -p spotify,%any previous"),   { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl -p spotify,%any play-pause"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl -p spotify,%any play-pause"), { locked = true })

---- WORKSPACE RULES ----
-- Workspaces 1-10 open on the main monitor; the second one gets whatever is left
-- over. Move one across with SUPER+ALT+left/right.
for i = 1, 10 do
    hl.workspace_rule({ workspace = tostring(i), monitor = "DP-3", default = (i == 1) })
end

---- WINDOW RULES ----
hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name  = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

-- Spotify lives on the scratchpad: SUPER+S shows/hides it
hl.window_rule({
    name      = "spotify-scratchpad",
    match     = { class = "^spotify$" },
    workspace = "special:magic silent",
})

-- Small utility windows float
hl.window_rule({
    name  = "float-utilities",
    match = { class = "^(org.gnome.Loupe|org.gnome.FileRoller)$" },
    float = true,
})
