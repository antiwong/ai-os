-- Only start things that work without extra config.
hl.on("hyprland.start", function()
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("waybar")
    hl.exec_cmd("hyprpaper -c " .. os.getenv("HOME") .. "/.config/ai-os/theme/hyprpaper.conf")
    -- hypridle via ai-os-idle: per-machine ~/.config/ai-os/hypridle.conf if present; skipped when systemd runs it
    hl.exec_cmd("ai-os-idle")
    hl.exec_cmd("ai-os-power watch")
    hl.exec_cmd("mako")
    -- warmer screen at night (wlsunset; off if switched off from the bar)
    hl.exec_cmd("ai-os-nightlight start")
    -- reopen last session's terminals (and Claude sessions) on their workspaces, then keep the record up to date
    hl.exec_cmd("sh -c 'sleep 4; ai-os-session restore; exec ai-os-session watch'")
    -- volume/brightness OSD: waits for graphical.target and restarts on an early exit (ai-os-swayosd)
    hl.exec_cmd("ai-os-swayosd")
    hl.exec_cmd("nm-applet --indicator")
    -- CachyOS update icon in the waybar tray (cachy-update). Its /etc/xdg/autostart entry only runs under KDE or uwsm.
    hl.exec_cmd("sh -c 'command -v arch-update >/dev/null || exit 0; sleep 3; exec arch-update --tray'")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)

-- These stay at top level: a config reload drops all handlers and does not fire hyprland.start again.
-- Monitor hotplug: register new screens with a sensible scale; never leave every screen off
hl.on("monitor.added", function() hl.exec_cmd("ai-os-display hotplug") end)
hl.on("monitor.removed", function() hl.exec_cmd("ai-os-display safety") end)
-- A reload turns the laptop panel back on, so re-apply the lid state afterwards
hl.on("config.reloaded", function() hl.exec_cmd("ai-os-display lid") end)
