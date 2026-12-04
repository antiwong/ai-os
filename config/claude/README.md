# Claude Code: tab title, bell, status line

Linked by `scripts/05-link-dotfiles.sh`:

- `hooks/term-title.sh` -> `~/.claude/hooks/term-title.sh`
  Ghostty tab title = `<claimed bd issue> · <Claude's topic>` (folder name before the first topic).
  Rings the bell on Stop/Notification: Ghostty adds 🔔 to the title and a border on that split;
  SUPER+U (Hyprland) jumps to that window.
- `hooks/statusline-bd.sh` -> `~/.claude/hooks/statusline-bd.sh` (ccstatusline custom-command: `◆ <bd issue>`)
- `../ccstatusline/settings.json` -> `~/.config/ccstatusline/settings.json`

`~/.claude/settings.json` is not linked (Claude Code writes to it). It needs:

```json
"env": { "CLAUDE_CODE_DISABLE_TERMINAL_TITLE": "1" },
"statusLine": { "type": "command", "command": "/home/moovita/.npm-global/bin/ccstatusline", "padding": 0, "refreshInterval": 10 },
"hooks": {
  "SessionStart":     [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/term-title.sh", "timeout": 5 }] }],
  "UserPromptSubmit": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/term-title.sh", "timeout": 5 }] }],
  "PostToolUse":      [{ "matcher": "Bash", "hooks": [{ "type": "command", "command": "~/.claude/hooks/term-title.sh", "timeout": 5 }] }],
  "Stop":             [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/term-title.sh", "timeout": 5 }] }],
  "Notification":     [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/term-title.sh", "timeout": 5 }] }],
  "SessionEnd":       [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/term-title.sh", "timeout": 5 }] }]
}
```

The bd issue is tracked per session in `$XDG_RUNTIME_DIR/claude-term-title/<session_id>`:
set by `bd update <id> --claim` (or `--status in_progress`), cleared by `bd close <id>`.
