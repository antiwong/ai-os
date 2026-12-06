-- Cursor: Catppuccin (xcursor + hyprcursor in ~/.local/share/icons, from scripts/install-look.sh).
-- ai-os-theme writes the current theme's cursor to ~/.config/ai-os/theme/cursor.lua; Mocha until then.
-- A missing theme falls back to the default cursor.
local okc, cur = pcall(dofile, os.getenv("HOME") .. "/.config/ai-os/theme/cursor.lua")
if not okc or type(cur) ~= "table" then cur = {} end
local cursor_theme = cur.theme or "catppuccin-mocha-dark-cursors"
local cursor_size = cur.size or "24"
hl.env("XCURSOR_THEME", cursor_theme)
hl.env("HYPRCURSOR_THEME", cursor_theme)
hl.env("XCURSOR_SIZE", cursor_size)
hl.env("HYPRCURSOR_SIZE", cursor_size)
-- Wayland hints for toolkits/Electron apps (Chrome, Obsidian, VS Code)
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
-- KDE platform theme so Dolphin/Qt apps follow the colour scheme set by ai-os-theme (plasma-integration)
hl.env("QT_QPA_PLATFORMTHEME", "kde")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
-- Qt apps draw with Kvantum (Catppuccin theme chosen by ai-os-theme, installed by scripts/install-look.sh)
hl.env("QT_STYLE_OVERRIDE", "kvantum")
hl.env("GDK_BACKEND", "wayland,x11")
hl.env("MOZ_ENABLE_WAYLAND", "1")

-- GPU: this machine is AMD (Phoenix1), which needs nothing. If an NVIDIA driver is
-- loaded (e.g. an external GPU or a different machine), apply the usual Wayland vars.
local nv = io.open("/proc/driver/nvidia/version", "r")
if nv then
    nv:close()
    hl.env("LIBVA_DRIVER_NAME", "nvidia")
    hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")
    hl.env("NVD_BACKEND", "direct")
end

-- Rootless podman API socket, so docker-API tools (lazydocker, compose) find a runtime.
-- Needs: systemctl --user enable --now podman.socket
hl.env("DOCKER_HOST", "unix://" .. (os.getenv("XDG_RUNTIME_DIR") or "/run/user/1000") .. "/podman/podman.sock")
