# Turning CachyOS into ai-os

*Status as of 2026-11-22. Source of truth for tasks is beads (`bd list`); source of truth for configuration is this repo.*

## 1. What ai-os is

An Omarchy-style, keyboard-driven Hyprland desktop on the existing CachyOS install, built around AI coding agents. One theme drives the whole desktop, agents run in disposable git worktrees inside tmux, and everything is tracked in git so the machine can be rebuilt from this repo.

It is a layer on top of the machine you already had, not a new distro.

## 2. Starting point and constraints

| | |
|---|---|
| OS | CachyOS (Arch-based), KDE Plasma 6 on Wayland, fish login shell |
| Hardware | Laptop, AMD Phoenix1 iGPU (no dGPU), 1920x1200 panel |
| Login | plasma-login-manager (not SDDM); lists sessions from `/usr/share/wayland-sessions` |
| Existing safety | snapper + snap-pac + limine-snapper-sync, btrfs |

Constraints that shaped the design:
- **Plasma stays as the fallback.** Hyprland is an extra session, selected at the login screen.
- **Don't run the Omarchy installer.** It assumes a fresh Arch install. Ideas were copied, not the script.
- **Official repos first.** AUR packages are installed by you, from commands in scripts you review. `sudo` is never run by the agent.
- **Keep what works.** QGIS stays on flatpak 3.28 LTS; Obsidian, VS Code and Chrome are kept (with Wayland flags).

## 3. Architecture

Five layers, each independent enough to fail without taking down the others.

```
 Safety      snapper (root + home) -> limine boot menu -> ai-os-update, docs/updates.md
 AI work     Obsidian capture + agent notes (done); voice, local/remote models (parked)
 AI coding   Claude Code scratchpad, agent worktrees, nvim, MCP, lazygit
 Desktop     Hyprland + waybar + fuzzel + mako + swayosd + hyprlock, one theme
 Foundation  this repo (symlinked dotfiles) + beads task tracking
```

### Repo layout
```
config/   hypr waybar mako fuzzel swayosd ghostty tmux nvim fish mise mcp sandbox systemd flags themes
scripts/  00-05 numbered setup scripts, plus the ai-os-* commands (theme, update, power, sandbox, ...)
docs/     this file, plan.md (decisions), updates.md (update + rollback), sandbox.md,
          local-models.md (parked), hotkeys.md (keys, gestures, tmux, nvim)
```
`config/` and `scripts/` are symlinked into `~/.config` and `~/.local/bin` by `scripts/05-link-dotfiles.sh`. **Edit files in the repo, not in `~/.config`.** Generated files (theme output, btop/lazygit config, wallpapers) are rebuilt by `ai-os-theme` and are not tracked.

## 4. What was built

### Foundation
- **beads** (`bd`) with a local Dolt database tracks every task; this document describes the closed ones.
- **Dotfiles** are plain symlinks managed by one idempotent script (`--dry-run` supported; existing files are kept as `.bak.<timestamp>`). chezmoi and stow were considered and skipped: neither was installed and the symlink repo already existed.
- **Snapshots**: `root` and `home` both have timeline snapshots; `04-setup-snapper.sh` closed the gaps (home config, user access, timers).

### Desktop (Hyprland: Lua config on 0.57+, hyprlang on 0.53)
- Both formats live side by side in `config/hypr` (see `docs/ubuntu.md`). Config split into `monitors / input / env / look / binds / rules / autostart`, started through uwsm.
- **Keys** are Omarchy-style: `SUPER+RETURN` terminal, `SUPER+SPACE` launcher, `SUPER+1..0` workspaces, `SUPER+ESCAPE` system menu. Full list in `~/Desktop/ai-os-hotkeys.html`.
- **waybar** with pill-styled status modules; bluetooth and volume are clickable (floating `bluetui`, `pavucontrol`); Wi-Fi is the nm-applet icon in the tray (menu to pick a network, right click for settings).
- **fuzzel** launcher and system menu, **mako** notifications, **swayosd** volume/brightness OSD, **hyprlock/hypridle** lock and idle, **hyprpaper** wallpaper.
- **Screenshots**: hyprshot + satty (annotate) + cliphist (clipboard history).
- **Displays** (`ai-os-display`, `SUPER+SHIFT+M` or the system menu): pick a layout (extend right/left, mirror; laptop-only and external-only for the current session), set a scale (only fractional scales that divide the resolution evenly are offered, with the logical resolution shown and one suggested from the monitor's physical size) and a resolution/refresh rate. Choices are saved per monitor description in `~/.config/ai-os/monitors.json` and written as rules to `~/.config/ai-os/monitors.lua` and `monitors.conf`, which `config/hypr/monitors.lua` / `monitors.conf` load, so settings follow a monitor to another port and survive reboots. When a new monitor appears it is registered automatically with a suggested scale (about 1.5 for a 32-inch 4K); when one disappears, a check makes sure not every screen is off. Tested on the real laptop + Dell 4K (scale, invalid scale, mode, both layouts, mirror, session-only modes, menu via simulated typing) and with a virtual monitor for the plug/unplug events; not tested with a physically unplugged cable.
- **Trackpad** (`config/hypr/input.conf`): natural scrolling, tap-to-click and tap-and-drag, two-finger click = right click, palm rejection; 3-finger swipe left/right switches workspace, 3-finger up opens the launcher, 4-finger up/down opens the Claude scratchpad / system menu, `SUPER` + 3/4-finger swipe moves / resizes a window. Applied and accepted by Hyprland, but not tried with real fingers.
- **Mixed apps**: GTK and Qt/KDE (Dolphin) follow the theme; Chrome, Code and Obsidian get Wayland flags from one shared file. HiDPI: the laptop panel is pinned to scale 1.0.

### One theme for everything
`ai-os-theme [name]` (or `SUPER+SHIFT+T`) renders templates from `config/themes/templates/` using a small palette file per theme (`catppuccin-mocha` default, `catppuccin-latte`, `gruvbox-dark`, `tokyo-night`) and reloads the apps. Covered: waybar, mako, fuzzel, hyprlock, hypr borders, swayosd, ghostty, tmux, neovim (catppuccin flavour + palette overrides), btop, lazygit, lazydocker, wallpaper, GTK and Qt colour scheme. To add a theme, add `config/themes/<name>/colors.env`.

### AI coding layer
- **Claude Code scratchpad** (`SUPER+C`): a floating Ghostty on a hidden special workspace. First press launches, later presses show/hide; the session keeps running.
- **Screenshot to agent** (`SUPER+SHIFT+A`): capture a region, open the scratchpad, type `@<path>` so you only add the question.
- **Agent worktrees** (`agent <branch>` / `ai-os-agent`): one git worktree and one tmux window per agent, so parallel agents never share a working tree. `ai-os-agents` lays out panes. tmux prefix is `Ctrl+Space`.
- **Runtimes** (mise): global node (LTS) and python 3.13 from `config/mise/config.toml`, activated in fish; a project's `mise.toml` overrides them (verified with node 22). uv stays for Python projects.
- **Neovim**: `claudecode.nvim` (`SPACE a ...`) shares buffers/selections with Claude Code and shows its diffs as nvim diffs.
- **Review tools**: `lazygit` (`SUPER+G`) and `lazydocker` (`SUPER+SHIFT+D`).
- **Shared MCP servers** (`config/mcp/servers.json`, applied with `ai-os-mcp claude`): filesystem (scoped to `~/code`), context7 (library docs), playwright, obsidian-agent (read/write on the vault's `Agent/` folder only). Secrets are never stored in the repo. No GitHub MCP server: only two repos are on GitHub and `gh` covers them.
- **Claude fleet** (`ai-os-fleet`, `SUPER+SHIFT+C`): one Claude session per bd issue, each in its own worktree (`bd/<id>`) and tmux window of `agents-<repo>`. `ai-os-fleet ls` shows each session's state (⚙ working, ⏳ waiting for you, ✅ done) and its last message; `peek`/`send` read and type into a session, so another agent can drive the fleet. Sessions commit and stop; you review and merge. `FLEET_AGENT=pi` runs pi on the MooVita models instead, on `bd/<id>-pi`, so both can work one issue. See `config/claude/README.md`.
- **Every terminal is agent-readable** (`ai-os-term`): Ghostty starts each window, tab and split in its own tmux session `t1`, `t2`, ... (`scripts/ai-os-term-shell`, no status bar, ended when the window closes). `ai-os-term ls` lists them with title, command and directory; `peek <s> [n]` reads the screen, `send <s> <text>` types a line, `keys <s> C-c` sends keys, `focus <s>` raises the window. Pane tints follow into tmux (`tint`, `config/zsh/ghostty-tint.zsh`).
- **Terminals survive a reboot** (`ai-os-session`): every 2 minutes it records which Ghostty terminals are open, their workspace and folder, and the Claude session in each (`~/.local/state/ai-os/session.json`). After login they reopen on the same workspaces without taking the focus, with `claude --resume <id>` (and the original flags) where Claude was running. A restored window starts its shell when you first look at its workspace. Tabs and splits are recorded too; each comes back as its own window.
- **Session awareness in Ghostty**: each Claude tab is titled `<bd issue> · <topic>`; the bell marks the tab, and a desktop notification titled with that label says it is waiting (⏳) or done (✅, with the first line of the reply). Ghostty only sends it when that split is unfocused; from a background tmux window it goes straight to mako, and clicking it jumps to the session.
- **Other agents** (2026-12-05): on the same task (one script for the hotkey doc and cheat sheet) Claude met every criterion in 1.5 min; pi on the MooVita pool committed in 3.7 min but lost a section and 18 entries; OpenCode on the same models stalled after 7 min and was removed. pi is fine for small, single-file edits; Claude stays the default.

### AI work layer
- **Obsidian** (personal vault): `SUPER+N` quick-captures a line to `Agent/Inbox.md` (`SUPER+SHIFT+N` saves the clipboard). Agents get the `obsidian-agent` MCP server, which can read/write only `Agent/` (inbox, `Memory/`, README). Your existing notes, including the `AI` folder, are not exposed. The vault syncs via Obsidian Sync, so captures appear on your other devices.
- **Models**: the MooVita models are reached through the LiteLLM gateway on `joma-worker3:4000` (Tailscale, OpenAI-compatible), used by pi (`~/.pi/agent/models.json`, key in `~/.pi/agent/gateway.key`, one key per machine from the gateway's `scripts/new-key.sh`) and Open WebUI. Aliases: `glm-box` (gpuws; serves whichever model is under evaluation there, so check before relying on it), `local`, `qwen-fukeong` and `qwen-joma`. Laptop-local models are parked: Ollama is set up (user service, Vulkan on the Radeon 780M) but disabled, and the 3B model that fits cannot drive an agent. See `docs/local-models.md`.
- **Chat** (`ai-os-webui`, or SUPER+SPACE → "chat"): Open WebUI on `http://127.0.0.1:3000`, a rootless podman quadlet (`config/containers/open-webui.container`, slim image pinned to v0.13.5, about 340 MB RAM). Its only model source is the joma-worker3 gateway; the key is a podman secret made from pi's key file (`ai-os-webui key` refreshes it). No login (localhost only), Ollama off, offline mode (no update checks, downloads or telemetry), so built-in document search (RAG) is not available. Chats live in the podman volume `open-webui`.
- **Dictation** (`SUPER+D`): `ai-os-dictate` (whisper.cpp `base.en`) exists but voice is **deferred** by the user; pipeline verified on silence only.

### Look
- **One dark palette**: Catppuccin Mocha everywhere by default (`ai-os-theme`, `SUPER+SHIFT+T`). Terminals stay dark in every theme, so ssh sessions keep their colours.
- **Terminal**: Ghostty with Iosevka Term Nerd Font, 92% opaque over Hyprland blur. Each window, tab or split can carry a faint tint (`tint`, `config/zsh/ghostty-tint.zsh`) so work is easy to tell apart.
- **Prompt**: zsh uses the powerlevel10k lean prompt with Catppuccin colours on top (`config/zsh/p10k-catppuccin.zsh`); fish keeps its own two-line prompt (`config/fish/functions/fish_prompt.fish`).
- **Bar**: a floating waybar pill with workspace app icons, a red pulse on a workspace where Claude waits, and a Claude session counter (`ai-os-claude-status`: click to jump to a waiting session).
- **Apps**: Catppuccin GTK 3/4 theme with mauve accent, Kvantum Catppuccin for Qt apps, Papirus icons with Catppuccin folder colours, Catppuccin cursors and the Inter UI font. All installed by `scripts/install-look.sh` (downloads are checksum-pinned) and switched per theme by `ai-os-theme`.
- **Wallpaper**: a soft "aurora" generated from the theme palette by `ai-os-wallpaper`; `SUPER+SHIFT+W` cycles through five variants, then any images in `~/Pictures/Wallpapers`.
- **Lock screen and notifications**: hyprlock shows the blurred desktop, a large clock and a round password field; mako notifications are rounded, group repeats and use a red border for critical ones. Do not disturb (`SUPER+CTRL+N` or the bell in the bar, `ai-os-dnd`) holds notifications until switched off; critical ones still show, and a waiting Claude session still turns its workspace red.
- **Night light**: `ai-os-nightlight` runs wlsunset at login (warm 4000 K from 19:00 to 07:00; change in `~/.config/ai-os/nightlight.conf`). The moon/sun in the bar switches it off and on, and the choice is kept.
- **Desktop effects**: rounding 12, soft shadows, blur behind see-through windows and the bar/launcher/notifications, a slowly turning gradient border and light dimming of unfocused windows, spring animations. Alerts never take the focus (`misc:focus_on_activate = false`). On battery, blur, shadows and animations are switched off (see Power).

### Power (laptop battery)
- Second tuning pass (2026-12-08): 11.2 W to 9.5 W, the looping border animation as a hidden redraw cost, kernel/udev/sysctl changes made outside the repo, and which powertop tunables were skipped: `docs/power.md`.
- `ai-os-power status` prints battery health, discharge draw, runtime estimate, profile and top CPU users. `ai-os-power watch` (autostarted by Hyprland) switches to the `power-saver` profile with effects off when you unplug, and back to `balanced` with effects on when you plug in. On hyprlang the mode is written to `~/.config/ai-os/power.conf`, which `hyprland.conf` sources last; `look.lua` reads the AC state at every load. Either way a Hyprland reload keeps the mode. Without a battery (desktop) only the effects are set and the power profile is left alone; on nouveau, blur is always off.
- Measured unplugged (2026-11-22, light use): about 8.7 W, roughly 5.5 h on a battery at 84% of its design capacity (271 cycles). The processor sat in deep sleep 96% of the time. Effects off saved about 0.3 W and dropping brightness from 70% to 20% only 0.2 W, so neither is a big lever; draw also swings by about 1 W with activity.
- Claude's statusline used to run `npx ccstatusline` on every refresh (about 0.55-0.8 CPU-seconds each). It now runs the installed binary (about 0.19). The setting is in `~/.claude/settings.json`, outside this repo.
- **AMD panel power saving does not work on this setup, and it can't be fixed from a script.** The sysfs control (`panel_power_savings`, level 0-4) answers every write with "Device or resource busy". The kernel source shows why: the same setting is a DRM connector property (`adaptive backlight modulation`, read with `modetest -M amdgpu -c`), and once any program sets it to something other than `sysfs`, sysfs writes are refused. Here it reads `off`; KWin (which runs the Plasma login screen) knows that property by name and Hyprland and aquamarine do not, so it was set before Hyprland started and persists. Only the DRM master (Hyprland) could change it back, and Hyprland has no setting for it (a non-master `modetest -w` is refused with "Permission denied"). `ai-os-panel` (`status`, `why`, `set`, `test`, `install`, `uninstall`) still works as a diagnostic and would work on a setup where nothing holds the property. Its measuring logic was verified against a simulated sysfs; no real saving was measured. Since the control can't be used here, the udev rule it installs is pointless and `ai-os-panel uninstall` removes it. Chrome was deliberately left alone at the user's request.

### Safety
- **Agent sandbox** (`ai-os-sandbox`, see `docs/sandbox.md`): runs Claude Code with permissions skipped inside a rootless podman container that sees only the project, a private Claude config and the login file. Tested: host secrets hidden, system paths read-only, worktrees and offline mode work, Claude authenticates. Network is not filtered.
- `ai-os-update` (also in the system menu): lists pending updates, takes named root + home snapshots, runs `paru -Syu`, flatpak, re-links dotfiles, then reports reboot needs, `.pacnew` files, orphans and failed units. `docs/updates.md` has the rollback ladder, from one package to a full Limine snapshot boot.

## 5. Daily workflow

1. Open a terminal (`SUPER+RETURN`); tmux gives panes, `prefix+A` makes a main pane plus two agent panes.
2. Start an agent on a branch: `agent feature-x` (its own worktree and tmux window).
3. Need a quick answer without leaving what you are doing: `SUPER+C`.
4. Something looks wrong on screen: `SUPER+SHIFT+A`, select it, ask.
5. Review what agents changed in `lazygit` before merging.
6. Weekly: `SUPER+ESCAPE` -> Update, then merge `.pacnew` files if the report lists any.

## 6. Rebuilding on a fresh install
1. Install CachyOS, enable snapper per `scripts/04-setup-snapper.sh`.
2. `git clone` this repo to `~/code/ai-os`.
3. Run the numbered scripts in order (see `README.md`): beads/dolt, Hyprland stack, verify, optional AUR extras.
4. `scripts/05-link-dotfiles.sh`, then `ai-os-theme catppuccin-mocha` and `mise install`.
5. `ai-os-mcp claude` to restore MCP servers; `systemctl --user enable --now podman.socket`; `ai-os-sandbox build` if you use the sandbox.
6. Packages used beyond the base install: `podman`, `mise`, `lazygit`, `lazydocker`, `whisper-cpp` (optional), `ollama` + `ollama-vulkan` (optional), `libxcrypt-compat` (only for `bbl`), `inter-font` (optional).
7. Not in this repo: the `bbl` binary, Bible packs, colour filter and Obsidian plugin (they are in the private
   `antiwong/bbl-niv` repo, installed by its `install.sh`). Not in git at all: browser profiles, Obsidian vaults, git identity, tokens.

## 7. Known gaps and caveats
- **Containers**: rootless podman with `DOCKER_HOST` pointing at its user socket; there is no `docker` command (add `podman-docker` if scripts need one).
- **Voice dictation** is deferred (`ai-os-6yv.3`); the `SUPER+D` bind is still active.
- Only 14 GB RAM, shared with the iGPU, which is why models are planned to run remotely.
- `libxcrypt-compat` was added only because the copied `bbl` binary needs `libcrypt.so.1`.
- `.pacnew` files: the six pending ones were reviewed and cleared on 2026-11-22 (kept the tuned mirrorlists and NetworkManager resolver; enabled `CheckSpace`). New ones appear in the `ai-os-update` health report.
- Outside the repo (not versioned): `~/.claude/settings.json` (statusline), the `Agent/` folder in the Obsidian vault, `~/.ollama`, the Claude login and sandbox config under `~/.local/share/ai-os/`.
- Some tools replace symlinks when they write (e.g. nvim's `lazy-lock.json`); re-run `05-link-dotfiles.sh` to restore.
- Window rules only apply to windows opened after a reload.
- Several pieces were verified by running them, but not every hotkey was pressed on the real keyboard; see commit messages and bead close reasons for what was and was not tested.

## 8. Roadmap (open beads)
Beads in this repo's database (`bd ready`):

| Bead | Item |
|---|---|
| ai-os-ql4.7 | Ubuntu desktop: real login test on both 4K screens (`scripts/06-manual-checks.sh`) |
| ai-os-ijp | Verify the Ubuntu-side look changes on the CachyOS laptop (Hyprland 0.57 Lua config) |
| ai-os-e39 | Catppuccin login screen (deferred: GDM has no supported theming) |

Tracked on the CachyOS laptop's beads database, not yet synced here:

| Bead | Item |
|---|---|
| ai-os-atz | Battery life: remaining levers are small; panel power saving is blocked (see Power) |
| ai-os-6uj.7 | Evaluate OpenCode / aider as model-agnostic agents |
| ai-os-6yv.3 | Voice dictation (deferred; built, untested on a real voice) |
| ai-os-x51 | GitHub MCP server (needs a token) |

Local models are bounded by shared memory on the iGPU; expect small quantised models (3-4B), not 70B.
