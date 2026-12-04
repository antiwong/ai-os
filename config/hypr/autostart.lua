-- Only start things that work without extra config.
hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("waybar")
    hl.exec_cmd("hyprpaper -c " .. os.getenv("HOME") .. "/.config/ai-os/theme/hyprpaper.conf")
    -- Ubuntu's package runs hypridle as a systemd user service: start it here only when that is not active
    hl.exec_cmd("sh -c 'systemctl --user is-active -q hypridle.service || exec hypridle'")
    hl.exec_cmd("ai-os-power watch")
    hl.exec_cmd("mako")
    hl.exec_cmd("swayosd-server")
    hl.exec_cmd("nm-applet --indicator")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)

-- These stay at top level: a config reload drops all handlers and does not fire hyprland.start again.
-- Monitor hotplug: register new screens with a sensible scale; never leave every screen off
hl.on("monitor.added", function() hl.exec_cmd("ai-os-display hotplug") end)
hl.on("monitor.removed", function() hl.exec_cmd("ai-os-display safety") end)
-- A reload turns the laptop panel back on, so re-apply the lid state afterwards
hl.on("config.reloaded", function() hl.exec_cmd("ai-os-display lid") end)
