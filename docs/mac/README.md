# ai-os on macOS (plan)

Goal: a Mac that works like the CachyOS ai-os machines: auto-tiling windows, the same keys,
a keyboard launcher and system menu, the AI coding layer (Claude scratchpad, fleet, agent-readable
terminals), Catppuccin Mocha with the mauve accent.
Status: **plan only, nothing installed or tested on a Mac.** Tracked in beads: `ai-os-1zq`.

Hyprland, fuzzel, waybar, mako, swayosd and most `ai-os-*` desktop scripts are Wayland/Linux only.
The terminal and AI layers (Ghostty, tmux, zsh/fish, nvim, mise, Claude Code, bd, MCP) are cross-platform
and mostly carry over unchanged. Mac configs live in `docs/mac/` until tested, then move to `config/mac/`.

Legend for the "How" column:
**Same** = same tool and config, copy or symlink · **Port** = script needs a macOS branch ·
**Mac tool** = replaced by a Mac app · **Native** = macOS does it built in · **None** = no good equivalent.

## 1. Desktop

| CachyOS ai-os | Mac equivalent | How |
|---|---|---|
| Hyprland dwindle tiling, gaps 6/12, `preserve_split` | **AeroSpace** (`brew install --cask nikitabobko/tap/aerospace`), tiles layout, same gaps | Mac tool |
| Workspaces SUPER+1..0, move with SHIFT | AeroSpace workspaces `workspace N` / `move-node-to-workspace N` | Mac tool |
| Scratchpad (SUPER+S) | AeroSpace workspace `S` | Mac tool |
| Float toggle, pseudo-tile, toggle split | `layout floating tiling`, (no pseudo-tile), `layout tiles horizontal vertical` | Mac tool |
| Window rules (`rules.lua`: float dialogs, popups) | AeroSpace `[[on-window-detected]]` rules | Mac tool |
| SUPER+U jump to the window that rang the bell | `workspace-back-and-forth` (last workspace); bell-aware jump needs a script (see §3) | Port |
| fuzzel launcher (SUPER+SPACE) | **Raycast** (`brew install --cask raycast`), replaces Spotlight's key | Mac tool |
| `ai-os-menu` system menu (SUPER+ESC) | Raycast: a "System" script command or quicklinks: Lock, Sleep, Restart, Shut Down, Log Out, Update, Theme, Displays | Mac tool |
| `ai-os-dmenu` (fuzzel picker on the focused screen) | `choose-gui` (`brew install choose-gui`, `… \| choose`) or Raycast script commands | Mac tool |
| cliphist picker (SUPER+CTRL+V) | Raycast Clipboard History | Mac tool |
| waybar (pill modules, workspace icons, tray) | macOS menu bar (Native), or **SketchyBar** (`brew install FelixKratz/formulae/sketchybar`) with AeroSpace workspace items to look like waybar | Mac tool |
| Waybar Claude counter + red pulse on waiting workspace | SketchyBar item that runs `ai-os-claude-status` (needs a plain-text output mode) | Port |
| mako notifications, grouping, critical = red border | Notification Center | Native |
| DND (SUPER+CTRL+N, `ai-os-dnd`) | Focus modes; toggle from a script with a Shortcuts shortcut (`shortcuts run "Toggle DND"`) | Native + Port |
| swayosd volume/brightness OSD, media keys | Built in | Native |
| hyprlock / hypridle (lock, idle) | Lock Screen settings, Ctrl+Cmd+Q, `pmset displaysleepnow` | Native |
| SUPER+L lock | Raycast "Lock Screen" hotkey | Native |
| Screenshots (`ai-os-shot`: region/output/window, satty annotate, to clipboard) | Cmd+Shift+3/4/5, Cmd+Ctrl+Shift+4 to clipboard; `screencapture -i -c` from scripts; Markup for annotate (or CleanShot X, paid) | Native |
| `ai-os-display` (layouts, scales, mirror, lid) | System Settings > Displays; `displayplacer` (brew) for scripted layouts; clamshell mode is built in | Native + Mac tool |
| `ai-os-display-diag`, dock hotplug log | Not needed (Linux DRM/MST debugging) | None |
| Trackpad: natural scroll, tap, 2-finger right click | Built in | Native |
| 3-finger swipe = workspace | macOS swipes switch macOS Spaces, not AeroSpace workspaces: **SwipeAeroSpace** | Mac tool |
| 3-finger up = launcher, 4-finger = Claude / menu | No scriptable gestures built in; BetterTouchTool (paid) if wanted | Mac tool (optional) |
| Night light (`ai-os-nightlight`, wlsunset 19:00-07:00) | Night Shift, custom schedule 19:00-07:00 | Native |
| uwsm, `ai-os-session-check`, `ai-os-swayosd`, `ai-os-idle`, `ai-os-hypr`, `ai-os-binds-check` | Not needed (Hyprland session plumbing). A Mac binds check could compare `aerospace.toml` with `binds.lua` | None |

## 2. Look

| CachyOS ai-os | Mac equivalent | How |
|---|---|---|
| Catppuccin Mocha everywhere, `ai-os-theme` (SUPER+SHIFT+T) | `ai-os-theme` with a macOS branch: render only the portable templates (tmux, nvim, btop, lazygit, lazydocker, fish), skip hypr/fuzzel/mako/waybar/swayosd/hyprlock; set macOS dark/light with `osascript -e 'tell app "System Events" to tell appearance preferences to set dark mode to true'` | Port |
| GTK/Kvantum Catppuccin, Papirus icons, Catppuccin cursors | macOS dark mode + **purple** accent and highlight colour (closest to mauve) | Native |
| Inter UI font, Iosevka Term Nerd Font | `brew install --cask font-inter font-iosevka-term-nerd-font` | Same |
| Ghostty 92% opacity over blur | Ghostty `background-opacity = 0.92` + `background-blur = true` (macOS) | Same + 1 line |
| Rounding 12, soft shadows | macOS windows are rounded and shadowed already | Native |
| Slowly turning gradient border on the focused window | **JankyBorders** (`brew install FelixKratz/formulae/borders`): gradient mauve border on the focused window; it does not rotate | Mac tool |
| Dim unfocused windows | No good equivalent | None |
| Aurora wallpaper (`ai-os-wallpaper`, ImageMagick), SUPER+SHIFT+W cycles | Same script (ImageMagick from brew), set it with `osascript -e 'tell app "System Events" to tell every desktop to set picture to POSIX file "…"'` | Port |
| zsh p10k Catppuccin prompt, fish prompt | Same files | Same |
| Ghostty tints per window (`ghostty-tint.zsh`) | Same (OSC escape codes) | Same |

## 3. AI coding layer

| CachyOS ai-os | Mac equivalent | How |
|---|---|---|
| Ghostty config (`config/ghostty`) | Same file; drop the `gtk-*` lines (ignored on macOS anyway); `command` must use `/bin/zsh`, not `/usr/bin/zsh` | Same + small edit |
| F12 quick terminal (`ai-os-quickterm`, D-Bus) | Ghostty `keybind = global:f12=toggle_quick_terminal` (needs Accessibility permission) | Same tool, other trigger |
| Every terminal agent-readable (`ai-os-term-shell`, `ai-os-term`: tmux `t1`, `t2` …) | Same: tmux + bash scripts | Same (check GNU-isms, §7) |
| Claude scratchpad (SUPER+C, `ai-os-claude`, hidden special workspace) | Script on an AeroSpace bind: find a Ghostty window titled `claude` (`aerospace list-windows --all`), focus it or move it to a hidden workspace; else `open -na Ghostty --args --title=claude -e claude` | Port |
| Screenshot to agent (SUPER+SHIFT+A, `ai-os-shot-agent`) | `screencapture -i <png>`, open the scratchpad, type `@<path> ` with `osascript -e 'tell app "System Events" to keystroke "…"'` | Port |
| Agent worktrees (`ai-os-agent`, `ai-os-agents`) | Same (git + tmux) | Same |
| Claude fleet (`ai-os-fleet`, SUPER+SHIFT+C) | Same core; replace fuzzel with `choose`/fzf and `notify-send` with `osascript -e 'display notification …'` or `terminal-notifier` | Port |
| Tab titles, bell, "waiting/done" notifications (`config/claude/hooks/term-title.sh`) | Same hook; notification via `osascript`/`terminal-notifier` instead of `notify-send` | Port |
| `ai-os-claude-status` | Same logic; output for SketchyBar instead of waybar JSON | Port |
| Terminals survive a reboot (`ai-os-session`, every 2 min) | Same idea: workspace from `aerospace list-windows`, timer from a **launchd** LaunchAgent (`StartInterval 120`) instead of the Hyprland autostart | Port |
| ccstatusline + `statusline-bd.sh` | Same (`~/.claude/settings.json`, `~/.config/ccstatusline`) | Same |
| Neovim + claudecode.nvim, lazy.nvim | Same config (`brew install neovim`) | Same |
| lazygit (SUPER+G), lazydocker (SUPER+SHIFT+D) | Same (`brew install lazygit lazydocker`); AeroSpace binds open them in Ghostty | Same |
| mise runtimes (node LTS, python 3.13), uv | Same (`brew install mise uv`) | Same |
| MCP servers (`config/mcp/servers.json`, `ai-os-mcp claude`) | Same; filesystem server scoped to `~/code` | Same |
| beads (`bd`) + Dolt | Same (`brew install dolt`; bd from its release binary) | Same |
| Agent sandbox (`ai-os-sandbox`, rootless podman) | podman runs in a VM on macOS (`podman machine init/start`); mounts under `/Users` work, but user-namespace and SELinux options differ: needs a macOS branch and a re-test of the isolation claims in `docs/sandbox.md` | Port (test) |

## 4. AI work layer

| CachyOS ai-os | Mac equivalent | How |
|---|---|---|
| Obsidian + quick capture (SUPER+N, `ai-os-note`; SHIFT = clipboard) | Same app and vault; capture through a Raycast script command with a text argument; `pbpaste` instead of `wl-paste` | Port |
| `obsidian-agent` MCP (vault `Agent/` only) | Same; vault path differs | Same |
| MooVita models via LiteLLM on `joma-worker3:4000` (Tailscale), pi | Tailscale macOS app; same `~/.pi/agent/models.json`, new per-machine key | Same |
| Open WebUI (`ai-os-webui`, podman quadlet) | Quadlets are systemd-only: `podman run -d --restart=always` on the podman machine, or OrbStack; same image and gateway | Port |
| Local models (ollama, parked here for RAM) | Ollama macOS app; Apple Silicon unified memory and Metal make local models more practical than on this laptop | Mac tool |
| Dictation (SUPER+D, whisper.cpp, deferred) | macOS Dictation (built in, press the mic key / Fn twice); or `brew install whisper-cpp` (Metal) + `osascript` typing | Native |

## 5. System, safety, updates

| CachyOS ai-os | Mac equivalent | How |
|---|---|---|
| Dotfiles symlinks (`05-link-dotfiles.sh`) | Same script with a macOS branch: link only portable configs, add `~/.aerospace.toml`, SketchyBar, LaunchAgents | Port |
| Numbered install scripts (`01-install-hyprland.sh` …) | One **Brewfile** (`config/mac/Brewfile`, `brew bundle`) | Mac tool |
| snapper snapshots + limine boot rollback | Time Machine (local APFS snapshots hourly when on); `tmutil localsnapshot` before updates; no boot-menu rollback | Native |
| `ai-os-update` (snapshot, paru, flatpak, re-link, health report) | macOS branch: `tmutil localsnapshot`, `brew update && brew upgrade`, `brew upgrade --cask`, `softwareupdate -l`, re-link dotfiles, `brew doctor` | Port |
| `ai-os-power` (battery status, power-saver on unplug, effects off) | `pmset -g batt`; Low Power Mode "only on battery" in System Settings; the effects step can turn JankyBorders and SketchyBar animation off on battery | Native + Port |
| `ai-os-panel` (AMD ABM), `docs/power.md` kernel tuning | Not applicable | None |
| systemd user units (`ollama.service`), Hyprland autostart | launchd LaunchAgents in `~/Library/LaunchAgents` (`config/mac/launchd/`), AeroSpace `after-startup-command`, Login Items | Mac tool |
| Electron/Chrome Wayland flags (`config/flags`) | Not needed | None |
| Moovita VPN | macOS OpenVPN Connect installer (see the `moovita-vpn-client` skill) | Mac tool |
| QGIS 3.28 LTS (flatpak) + Moovita plugins | QGIS 3.28 LTR macOS installer from qgis.org; plugins go in `~/Library/Application Support/QGIS/QGIS3/profiles/default/python/plugins/` | Mac tool |

## 6. Modifier key: open decision

On Linux everything is on SUPER. On a Mac, Cmd is taken by the apps (Cmd+W, Cmd+T, Cmd+C …),
so the window keys need another modifier:

- **Alt (Option)**: AeroSpace's default. Downside: Alt+letter types special characters (å, ∫ …);
  bound keys stop typing them.
- **Caps Lock as Hyper** (Cmd+Ctrl+Opt+Shift, Raycast's "Hyper Key" setting): no conflicts,
  but every bind becomes Caps+key and SHIFT variants need a second key.

Recommendation: Alt for windows/workspaces (same keys as SUPER), Hyper for app launchers.

## 7. Porting scripts: what breaks on macOS

- **GNU vs BSD tools**: `sed -i` (BSD needs `sed -i ''`), `date -d`, `readlink -f`, `stat -c`, `grep -P`, `timeout`.
  Either `brew install coreutils gnu-sed grep` and put the gnubin dirs first in `PATH`, or write portable code.
  The first is quicker and keeps one script for both systems.
- **bash 3.2** is the system bash: `brew install bash` for scripts that use `mapfile`, `declare -A` or `${var,,}`.
- Paths: `/usr/bin/zsh` → `/bin/zsh` (or brew's `/opt/homebrew/bin/zsh`); `~/.local/state` and `~/.cache` work but are not created by default.
- Linux-only commands to swap: `notify-send` → `osascript display notification`, `wl-copy`/`wl-paste` → `pbcopy`/`pbpaste`,
  `wtype` → `osascript … keystroke`, `hyprctl` → `aerospace`, `fuzzel` → `choose`/Raycast, `systemctl` → `launchctl`.
- Pattern: keep one `ai-os-*` script and branch on `uname` where the change is a few lines; add a mac-only
  script only where the logic differs (scratchpad, session restore).

## 8. Key map (SUPER → Alt)

| Hyprland | Action | AeroSpace / Raycast / Ghostty |
|---|---|---|
| SUPER+RETURN | terminal | `alt-enter = 'exec-and-forget open -na Ghostty'` |
| SUPER+SPACE | launcher | Raycast hotkey Alt+Space |
| SUPER+ESC | system menu | Raycast hotkey to the "System" command |
| SUPER+CTRL+V | clipboard history | Raycast Clipboard History hotkey |
| SUPER+C / SHIFT+C | Claude scratchpad / fleet | `alt-c` / `alt-shift-c` → `exec-and-forget ai-os-claude` / `ai-os-fleet pick` (ported) |
| SUPER+SHIFT+A | screenshot to agent | `alt-shift-a` → `ai-os-shot-agent` (ported) |
| SUPER+G / SHIFT+D | lazygit / lazydocker | `alt-g` / `alt-shift-d` → Ghostty `-e lazygit` / `-e lazydocker` |
| SUPER+F / B | files / browser | `alt-f` / `alt-b` → `open -a Finder` / `open -a "Google Chrome"` |
| SUPER+N / SHIFT+N | note / note from clipboard | Raycast script command hotkeys |
| SUPER+W | close window | `alt-w = 'close'` |
| SUPER+T | float toggle | `alt-t = 'layout floating tiling'` |
| SUPER+J | flip split | `alt-j = 'layout tiles horizontal vertical'` |
| (new) SUPER+M | maximise toggle | `alt-m = 'fullscreen'` |
| SUPER+arrows | focus | `alt-left = 'focus left'` … |
| SUPER+SHIFT+arrows | move window | `alt-shift-left = 'move left'` … |
| SUPER+CTRL+arrows | resize | `alt-ctrl-left = 'resize width -40'` … |
| SUPER+1..0 | workspace | `alt-1 = 'workspace 1'` … |
| SUPER+SHIFT+1..0 | move to workspace | `alt-shift-1 = 'move-node-to-workspace 1'` … |
| SUPER+S / SHIFT+S | scratchpad | `alt-s = 'workspace S'`, `alt-shift-s = 'move-node-to-workspace S'` |
| SUPER+U | last window | `alt-u = 'workspace-back-and-forth'` |
| SUPER+L | lock | Raycast Lock Screen hotkey (or Ctrl+Cmd+Q) |
| SUPER+SHIFT+T / W | theme / wallpaper | `alt-shift-t` / `alt-shift-w` → `ai-os-theme` / `ai-os-theme wall` (ported) |
| SUPER+SHIFT+M | displays | System Settings > Displays (Raycast quicklink) |
| F12 | quick terminal | Ghostty `keybind = global:f12=toggle_quick_terminal` |
| Print keys | screenshots | Cmd+Shift+3/4/5 (built in) |

## 9. Draft `~/.aerospace.toml` (untested)

```toml
config-version = 2
start-at-login = true
auto-reload-config = true
default-root-container-layout = 'tiles'
default-root-container-orientation = 'auto'
# JankyBorders for the focused-window border (see §2)
after-startup-command = ['exec-and-forget borders active_color=0xffcba6f7 inactive_color=0x00000000 width=4.0']

# same spacing as Hyprland (gaps_in 6, gaps_out 12)
gaps.inner.horizontal = 6
gaps.inner.vertical   = 6
gaps.outer.left = 12
gaps.outer.bottom = 12
gaps.outer.top = 12
gaps.outer.right = 12

[mode.main.binding]
alt-enter = 'exec-and-forget open -na Ghostty'
alt-c = 'exec-and-forget ~/.local/bin/ai-os-claude'
alt-g = 'exec-and-forget open -na Ghostty --args -e lazygit'
alt-w = 'close'
alt-t = 'layout floating tiling'
alt-j = 'layout tiles horizontal vertical'
alt-m = 'fullscreen'
alt-left = 'focus left'
alt-right = 'focus right'
alt-up = 'focus up'
alt-down = 'focus down'
alt-shift-left = 'move left'
alt-shift-right = 'move right'
alt-shift-up = 'move up'
alt-shift-down = 'move down'
alt-ctrl-left = 'resize width -40'
alt-ctrl-right = 'resize width +40'
alt-ctrl-up = 'resize height -40'
alt-ctrl-down = 'resize height +40'
alt-u = 'workspace-back-and-forth'
alt-s = 'workspace S'
alt-shift-s = 'move-node-to-workspace S'
alt-1 = 'workspace 1'
alt-shift-1 = 'move-node-to-workspace 1'
# ... 2-9, 0 = workspace 10

# float dialogs and small utility apps (like ai-os rules.lua)
[[on-window-detected]]
if.app-id = 'com.apple.systempreferences'
run = 'layout floating'
```

## 10. Phases

1. **Base** (no porting): Homebrew + Brewfile (aerospace, raycast, ghostty, tmux, neovim, mise, uv, lazygit,
   lazydocker, jq, fzf, dolt, coreutils, gnu-sed, bash, fonts), Accessibility permissions, link the portable
   configs (ghostty, tmux, nvim, zsh, fish, mise, ccstatusline, claude hooks), `ai-os-mcp claude`, Tailscale.
   Result: same terminal and Claude setup, tiling windows.
2. **Keys and look**: `aerospace.toml` from §9, Raycast (hotkeys, clipboard, system command, Catppuccin theme),
   JankyBorders, dark mode + purple accent, Night Shift schedule, Ghostty F12.
3. **Port the AI scripts**: `ai-os-claude`, `ai-os-shot-agent`, `ai-os-fleet`, `term-title.sh` notifications,
   `ai-os-note`, `ai-os-theme` (portable templates), `ai-os-update`. Shared helpers for notify/clipboard/type.
4. **Optional**: SketchyBar with workspaces and the Claude counter, `ai-os-session` via launchd,
   SwipeAeroSpace, sandbox on podman machine, Open WebUI, Ollama.
5. Record what worked in this file; move tested configs to `config/mac/`.

## 11. Open questions

- Which Mac (Apple Silicon? model, macOS version), and is it reachable over SSH for config checks?
- Modifier: Alt or Hyper (§6).
- Keep the macOS menu bar, or add SketchyBar to look like waybar?
- Login shell on the Mac: zsh (macOS default) or fish like here?
