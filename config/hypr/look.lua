-- Colours come from scripts/ai-os-theme (falls back to Catppuccin Mocha)
local ok, t = pcall(dofile, os.getenv("HOME") .. "/.config/ai-os/theme/hypr.lua")
if not ok then
    t = { active = { "rgba(cba6f7ee)", "rgba(b4befeee)" }, inactive = "rgba(45475aaa)", shadow = 0xee11111b }
end
-- On battery the eye-candy is switched off (see scripts/ai-os-power); reads AC state at load so a reload keeps it.
local on_ac = true
local f = io.open("/sys/class/power_supply/AC/online", "r")
if f then on_ac = (f:read("*l") == "1"); f:close() end
hl.config({
    general = {
        -- border 2 px so the focused window's border still reads at scale 1.25 with four windows per screen
        gaps_in = 6, gaps_out = 12, border_size = 2,
        col = {
            active_border   = { colors = t.active, angle = 45 },
            inactive_border = t.inactive,
        },
        resize_on_border = true,
        allow_tearing = false,
        layout = "dwindle",
    },
    decoration = {
        rounding = 12,
        active_opacity = 1.0, inactive_opacity = 0.96,
        -- unfocused windows a touch darker, so the focused one stands out; light apps (Chrome, Obsidian) stay readable
        dim_inactive = true, dim_strength = 0.12,
        -- macOS-style: large, soft, slightly offset shadow
        shadow = { enabled = on_ac, range = 40, render_power = 3, color = 0x55000000, offset = "0 12" },
        -- frosted-glass blur behind translucent windows
        blur = { enabled = on_ac, size = 10, passes = 3, vibrancy = 0.2, noise = 0.02, brightness = 1.0, contrast = 1.0 },
    },
    animations = { enabled = on_ac },
    dwindle = { preserve_split = true },
    -- focus_on_activate off: an app asking for attention (Ghostty bell, a link opened elsewhere) never takes the focus;
    -- its workspace turns red in waybar (urgent) instead
    -- allow_session_lock_restore: a lock screen that died can be replaced by a new hyprlock (no dead-lock screen)
    misc = { force_default_wallpaper = 0, disable_hyprland_logo = true, focus_on_activate = false,
             allow_session_lock_restore = true },
})

hl.curve("easeOutQuint", { type = "bezier", points = { {0.23, 1}, {0.32, 1} } })
hl.curve("spring",       { type = "bezier", points = { {0.34, 1.35}, {0.64, 1} } })
hl.curve("quick",        { type = "bezier", points = { {0.15, 0}, {0.1, 1} } })
hl.curve("steady",       { type = "bezier", points = { {0, 0}, {1, 1} } })
hl.animation({ leaf = "global",     enabled = true, speed = 10,  bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",    enabled = true, speed = 4,   bezier = "easeOutQuint", style = "popin 85%" })
hl.animation({ leaf = "fade",       enabled = true, speed = 3,   bezier = "quick" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4,   bezier = "spring",       style = "slide" })
-- bar menus, launcher and notifications pop in too
hl.animation({ leaf = "layers",     enabled = true, speed = 3,   bezier = "easeOutQuint", style = "popin 90%" })
-- the focused window's gradient border turns slowly: one full turn every 10 s (speed is in tenths of a second; Hyprland 0.57 caps it at 100).
-- The loop redraws every frame: measured 13% -> 5% Hyprland CPU idle when it is off (2026-12-08, docs/power.md).
-- animations.enabled = false alone did NOT stop it on 0.57.2, so it is switched off on battery here explicitly.
hl.animation({ leaf = "borderangle", enabled = on_ac, speed = 100, bezier = "steady",       style = "loop" })

-- never dim a fullscreen window (a video left playing on one screen while you work on the other)
hl.window_rule({ name = "no-dim-fullscreen", match = { fullscreen = true }, no_dim = true })
