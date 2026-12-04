# Claude Code: tab title, bell, status line

Linked by `scripts/05-link-dotfiles.sh`:

- `hooks/term-title.sh` -> `~/.claude/hooks/term-title.sh`
  Ghostty tab title = `<claimed bd issue> · <Claude's topic>` (folder name before the first topic).
  Rings the bell on Stop/Notification: Ghostty adds 🔔 to the title and a border on that split;
  SUPER+U (Hyprland) jumps to that window.
  Also sends a desktop notification (OSC 777 -> Ghostty -> mako) titled with the same label:
  `⏳ <label>` + Claude's message on Notification, `✅ <label>` + first line of the reply on Stop.
  Ghostty sends it only when that split is unfocused; clicking it focuses the split.
- `hooks/statusline-bd.sh` -> `~/.claude/hooks/statusline-bd.sh` (ccstatusline custom-command: `◆ <bd issue>`)
- `../ccstatusline/settings.json` -> `~/.config/ccstatusline/settings.json`

`~/.claude/settings.json` is not linked (Claude Code writes to it). It needs the following
(`notifications_disabled` drops Claude's generic notification; the hook sends a per-session one):

```json
"env": { "CLAUDE_CODE_DISABLE_TERMINAL_TITLE": "1" },
"preferredNotifChannel": "notifications_disabled",
"statusLine": { "type": "command", "command": "/home/moovita/.npm-global/bin/ccstatusline", "padding": 0, "refreshInterval": 10 },
"hooks": {
  "SessionStart":     [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/term-title.sh", "timeout": 5 }] }],
  "UserPromptSubmit": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/term-title.sh", "timeout": 5 }] }],
  "PostToolUse":      [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/term-title.sh", "timeout": 5 }] }],
  "Stop":             [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/term-title.sh", "timeout": 5 }] }],
  "Notification":     [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/term-title.sh", "timeout": 5 }] }],
  "SessionEnd":       [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/term-title.sh", "timeout": 5 }] }]
}
```

The bd issue is tracked per session in `$XDG_RUNTIME_DIR/claude-term-title/<session_id>`:
set by `bd update <id> --claim` (or `--status in_progress`), cleared by `bd close <id>`.

## Fleet: one Claude session per bd issue (`scripts/ai-os-fleet`)

Built on `ai-os-agent`: each issue gets a git worktree (`<repo>.worktrees/bd-<id>`, branch `bd/<id>`)
and a window in the tmux session `agents-<repo>`, running `claude` with the issue as its first prompt
(claim it, commit in the worktree, never push or merge).

```sh
ai-os-fleet ai-os-abc ai-os-def    # start two sessions and attach
ai-os-fleet -d --ready 3           # first 3 non-epic issues of `bd ready`, stay detached
ai-os-fleet ls                     # 1  ⚙   bd-ai-os-abc   <Claude's last message>
ai-os-fleet peek ai-os-abc 60      # read its screen
ai-os-fleet send ai-os-abc "yes, use option 2"
ai-os-fleet rm ai-os-abc           # close window + remove worktree (branch kept)
```

`ls`/`peek`/`send` are plain tmux, so another Claude session can drive the fleet too.
State per window (`@claude_state`, set by `term-title.sh`): ⚙ working, ⏳ waiting for you, ✅ done;
shown in the tmux status bar. Notifications from a background window or a detached session go
straight to mako (notify-send); clicking one selects that window and focuses the Ghostty window
whose title ends in ` · agents-<repo>` (tmux `set-titles-string`), or opens one if none is attached.

Other agents: `FLEET_AGENT=opencode ai-os-fleet <id>` starts OpenCode instead (its configured
default model, `/models` to switch; ⚙/⏳/✅ state and notifications are Claude-only).
OpenCode config: `config/opencode/opencode.jsonc` (default: the MooVita gateway on joma-worker3 that pi uses,
key read from `~/.pi/agent/gateway.key`; local ollama for smoke tests;
OpenCode-hosted models disabled).
