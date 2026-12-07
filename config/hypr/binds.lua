local mod = "SUPER"
local terminal = "ghostty"
local files    = "dolphin"
local browser  = "google-chrome-stable"
local launcher = "fuzzel"

-- Apps
hl.bind(mod .. " + RETURN",    hl.dsp.exec_cmd(terminal))
hl.bind(mod .. " + SPACE",     hl.dsp.exec_cmd(launcher))
hl.bind(mod .. " + F",         hl.dsp.exec_cmd(files))
hl.bind(mod .. " + B",         hl.dsp.exec_cmd(browser))
hl.bind(mod .. " + C",         hl.dsp.exec_cmd("ai-os-claude"))
-- Claude fleet: jump to a running session or start one for a ready bd issue (worktree + tmux window)
hl.bind(mod .. " + SHIFT + C", hl.dsp.exec_cmd("ai-os-fleet pick"))
hl.bind(mod .. " + G",         hl.dsp.exec_cmd(terminal .. " -e lazygit"))
-- lazydocker is not packaged everywhere (Ubuntu): say so instead of flashing an empty terminal
hl.bind(mod .. " + SHIFT + D", hl.dsp.exec_cmd("sh -c 'command -v lazydocker >/dev/null && exec " .. terminal .. " -e lazydocker; notify-send \"lazydocker is not installed\" \"See github.com/jesseduffield/lazydocker\"'"))
-- Quick terminal: F12 drops a Ghostty terminal from the top (toggle; hides when it loses focus)
hl.bind("F12",               hl.dsp.exec_cmd("ai-os-quickterm"))

-- System menu (screenshot, update, lock, power)
hl.bind(mod .. " + ESCAPE",    hl.dsp.exec_cmd("ai-os-menu"))

hl.bind(mod .. " + SHIFT + T", hl.dsp.exec_cmd("ai-os-theme"))
hl.bind(mod .. " + SHIFT + W", hl.dsp.exec_cmd("ai-os-theme wall"))

-- Windows
hl.bind(mod .. " + W",         hl.dsp.window.close())
hl.bind(mod .. " + T",         hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + P",         hl.dsp.window.pseudo())
hl.bind(mod .. " + J",         hl.dsp.layout("togglesplit"))
hl.bind(mod .. " + left",      hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + right",     hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + up",        hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + down",      hl.dsp.focus({ direction = "down" }))
-- Move the window within the layout (dwindle re-tiles it on that side)
for _, d in ipairs({ "left", "right", "up", "down" }) do
    hl.bind(mod .. " + SHIFT + " .. d, hl.dsp.window.move({ direction = d }))
end
-- Resize the window; hold to repeat
hl.bind(mod .. " + CTRL + left",  hl.dsp.window.resize({ x = -40, y = 0, relative = true }), { repeating = true })
hl.bind(mod .. " + CTRL + right", hl.dsp.window.resize({ x = 40,  y = 0, relative = true }), { repeating = true })
hl.bind(mod .. " + CTRL + up",    hl.dsp.window.resize({ x = 0, y = -40, relative = true }), { repeating = true })
hl.bind(mod .. " + CTRL + down",  hl.dsp.window.resize({ x = 0, y = 40,  relative = true }), { repeating = true })
-- Jump to the window that rang the bell (a Claude session that finished / needs input); else the last window
hl.bind(mod .. " + U",         hl.dsp.focus({ urgent_or_last = true }))
hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Workspaces: SUPER+1..0, SUPER+SHIFT+1..0 moves the window
for i = 1, 10 do
    local key = i % 10
    hl.bind(mod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Scratchpad
hl.bind(mod .. " + S",         hl.dsp.workspace.toggle_special("scratch"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:scratch" }))

-- Screenshots: Print = region to clipboard, SHIFT = annotate (satty, else swappy), SUPER = whole output
hl.bind("Print",               hl.dsp.exec_cmd("ai-os-shot region"))
hl.bind("SHIFT + Print",       hl.dsp.exec_cmd("ai-os-shot region annotate"))
hl.bind(mod .. " + Print",     hl.dsp.exec_cmd("ai-os-shot output"))
hl.bind(mod .. " + SHIFT + Print", hl.dsp.exec_cmd("ai-os-shot window"))
-- Screenshot a region and hand it to the Claude scratchpad
hl.bind(mod .. " + SHIFT + A", hl.dsp.exec_cmd("ai-os-shot-agent"))
-- Dictation: press to start listening, press again to transcribe and type at the cursor
hl.bind(mod .. " + D",         hl.dsp.exec_cmd("ai-os-dictate toggle"))
-- Quick note into the Obsidian vault (Agent/Inbox.md); SHIFT adds the clipboard instead
hl.bind(mod .. " + N",         hl.dsp.exec_cmd("ai-os-note"))
hl.bind(mod .. " + SHIFT + N", hl.dsp.exec_cmd("ai-os-note --clip"))
-- Do not disturb: hold notifications (bell in the bar)
hl.bind(mod .. " + CTRL + N",  hl.dsp.exec_cmd("ai-os-dnd toggle"))
-- Displays: layout, scale, resolution for external monitors
hl.bind(mod .. " + SHIFT + M", hl.dsp.exec_cmd("ai-os-display"))
-- Clipboard history picker (cliphist)
hl.bind(mod .. " + CTRL + V",  hl.dsp.exec_cmd("sh -c 'cliphist list | ai-os-dmenu --with-nth=2 | cliphist decode | wl-copy'"))

-- Lock
hl.bind(mod .. " + L",         hl.dsp.exec_cmd("loginctl lock-session"))

-- Session: exit via uwsm (falls back to hyprctl)
hl.bind(mod .. " + SHIFT + E", hl.dsp.exec_cmd("sh -c 'uwsm stop || ai-os-hypr exit'"))

-- Media keys (swayosd-client shows the OSD)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("swayosd-client --output-volume raise"),     { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("swayosd-client --output-volume lower"),     { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("swayosd-client --output-volume mute-toggle"), { locked = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("swayosd-client --input-volume mute-toggle"),  { locked = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("swayosd-client --brightness raise"),        { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("swayosd-client --brightness lower"),        { locked = true, repeating = true })
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

-- Lid: closed with an external screen = laptop panel off and windows move to the external; open = panel back.
hl.bind("switch:on:Lid Switch",  hl.dsp.exec_cmd("ai-os-display lid"), { locked = true })
hl.bind("switch:off:Lid Switch", hl.dsp.exec_cmd("ai-os-display lid"), { locked = true })
