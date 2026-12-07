# ai-os on macOS (plan)

Goal: a Mac that feels like the Hyprland machines: auto-tiling windows, the same keys,
a keyboard launcher and system menu, Catppuccin Mocha with the mauve accent.
Status: plan only, nothing installed. Tracked in beads (`bd search mac`).

Hyprland, fuzzel, waybar and the `ai-os-*` scripts do not run on macOS (Wayland/Linux only).
Each piece is replaced by a Mac tool; the configs live here in `docs/mac/` until they are tested,
then move to `config/mac/`.

## Tool map

| ai-os (Hyprland) | Mac | Notes |
|---|---|---|
| Hyprland dwindle tiling, workspaces, scratchpad | **AeroSpace** (`brew install --cask nikitabobko/tap/aerospace`) | i3-like tree tiling, own virtual workspaces, text config `~/.aerospace.toml`, no SIP changes |
| fuzzel launcher (SUPER+SPACE) | **Raycast** (`brew install --cask raycast`) | replaces Spotlight on the key |
| `ai-os-menu` system menu (SUPER+ESC) | Raycast commands: Lock Screen, Sleep, Restart, Shut Down, Log Out | a Raycast Quicklink/script command can group them |
| cliphist picker (SUPER+CTRL+V) | Raycast Clipboard History | built in |
| emoji / window switcher (ideas) | Raycast Emoji & Symbols, Switch Windows | built in |
| Ghostty + F12 quick terminal | Ghostty for macOS, `quick-terminal` with a global keybind | same `config.ghostty`, minus the Linux D-Bus bind |
| `ai-os-shot` screenshots | macOS Cmd+Shift+4 / 5 (built in), Raycast for annotate | |
| waybar | macOS menu bar (optional later: SketchyBar) | |
| mako notifications, DND | macOS Notification Center, Focus modes | |
| 3-finger swipe between workspaces | macOS gesture only switches macOS Spaces, not AeroSpace workspaces: SwipeAeroSpace (optional) | |
| Catppuccin Mocha theme | Raycast theme, Ghostty theme (same file), macOS dark mode + purple accent | |

## Modifier key: open decision

On Linux everything is on SUPER. On a Mac, Cmd is taken by the apps (Cmd+W, Cmd+T, Cmd+C ...),
so the window keys need another modifier:

- **Alt (Option)**: AeroSpace's default. Downside: Alt+letter types special characters (å, ∫ ...);
  bound keys stop typing them.
- **Caps Lock as Hyper** (Cmd+Ctrl+Opt+Shift, Raycast's "Hyper Key" setting): no conflicts,
  but every bind becomes Caps+key and SHIFT variants need a second key.

Recommendation: Alt for windows/workspaces (muscle memory: same keys as SUPER), Hyper for app launchers.

## Key map (SUPER -> Alt)

| Hyprland | Action | AeroSpace / Raycast |
|---|---|---|
| SUPER+RETURN | terminal | `alt-enter = 'exec-and-forget open -na Ghostty'` |
| SUPER+SPACE | launcher | Raycast hotkey Alt+Space |
| SUPER+ESC | system menu | Raycast hotkey to a "System" command group |
| SUPER+CTRL+V | clipboard history | Raycast Clipboard History hotkey |
| SUPER+W | close window | `alt-w = 'close'` |
| SUPER+T | float toggle | `alt-t = 'layout floating tiling'` |
| SUPER+J | flip split | `alt-j = 'layout tiles horizontal vertical'` |
| SUPER+arrows | focus | `alt-left = 'focus left'` ... |
| SUPER+SHIFT+arrows | move window | `alt-shift-left = 'move left'` ... |
| SUPER+CTRL+arrows | resize | `alt-ctrl-left = 'resize width -40'` ... |
| SUPER+1..0 | workspace | `alt-1 = 'workspace 1'` ... |
| SUPER+SHIFT+1..0 | move to workspace | `alt-shift-1 = 'move-node-to-workspace 1'` ... |
| SUPER+S / SHIFT+S | scratchpad | workspace `S`: `alt-s = 'workspace S'`, `alt-shift-s = 'move-node-to-workspace S'` |
| SUPER+U | last window | `alt-u = 'workspace-back-and-forth'` (closest equivalent) |
| SUPER+L | lock | Raycast Lock Screen hotkey (or macOS Ctrl+Cmd+Q) |
| F12 | quick terminal | Ghostty `keybind = global:f12=toggle_quick_terminal` |

## Draft `~/.aerospace.toml` (untested)

```toml
config-version = 2
start-at-login = true
auto-reload-config = true
default-root-container-layout = 'tiles'
default-root-container-orientation = 'auto'

# same spacing as Hyprland (gaps_in 6, gaps_out 12)
gaps.inner.horizontal = 6
gaps.inner.vertical   = 6
gaps.outer.left = 12
gaps.outer.bottom = 12
gaps.outer.top = 12
gaps.outer.right = 12

[mode.main.binding]
alt-enter = 'exec-and-forget open -na Ghostty'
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

## Steps (on the Mac)

1. Homebrew, then `brew install --cask nikitabobko/tap/aerospace raycast ghostty`.
2. Grant Accessibility to AeroSpace and Raycast (System Settings > Privacy & Security).
3. Copy the config above to `~/.aerospace.toml`; check every bind, fix, then commit it as `config/mac/aerospace.toml`.
4. Raycast: replace Spotlight hotkey, set Alt+Space, clipboard history, system commands, Catppuccin theme.
5. Ghostty: reuse `config/ghostty` (theme, font); add the F12 global quick terminal.
6. macOS: dark mode, purple accent, turn off "Displays have separate Spaces" if AeroSpace recommends it for multi-monitor.
7. Record in this file what worked and what did not.

## Open questions

- Which Mac (model, macOS version), and is it reachable over SSH for config checks?
- Modifier: Alt or Hyper (above).
- Keep the macOS menu bar, or add SketchyBar to look like waybar?
