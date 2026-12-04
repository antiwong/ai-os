#!/usr/bin/env bash
# Sets the terminal (Ghostty tab) title for a Claude Code session:
#   "<bd-id> <bd title> · <Claude's topic>"   or just the topic / project name.
# Claude Code's own title is disabled (CLAUDE_CODE_DISABLE_TERMINAL_TITLE=1) so it does not overwrite this.
# The bd issue is tracked per session: set by `bd update <id> --claim` (or --status in_progress),
# cleared by `bd close <id>`.
set -u
in=$(cat)
j() { jq -r "$1 // empty" <<<"$in"; }

sid=$(j .session_id); [ -n "$sid" ] || exit 0
event=$(j .hook_event_name)
cwd=$(j .cwd); transcript=$(j .transcript_path)
state_dir="${XDG_RUNTIME_DIR:-/tmp}/claude-term-title"; mkdir -p "$state_dir"
state="$state_dir/$sid"

if [ "$event" = "PostToolUse" ]; then
  cmd=$(j .tool_input.command)
  if [[ $cmd =~ bd[[:space:]]+update[[:space:]]+([A-Za-z0-9._-]+).*(--claim|--status[=[:space:]]+in_progress) ]]; then
    id=${BASH_REMATCH[1]}
    title=$(cd "$cwd" 2>/dev/null && bd show "$id" --json 2>/dev/null | jq -r 'if type=="array" then .[0] else . end | .title // empty')
    printf '%s\t%s\n' "$id" "$title" >"$state"
  elif [[ $cmd =~ bd[[:space:]]+close[[:space:]] ]] && [ -f "$state" ]; then
    id=$(cut -f1 "$state")
    [[ $cmd == *"$id"* ]] && rm -f "$state"
  else
    exit 0   # nothing changed; skip the rewrite
  fi
fi

[ "$event" = "SessionEnd" ] && rm -f "$state"

topic=""
[ -f "$transcript" ] && topic=$(grep '"type":"ai-title"' "$transcript" | tail -1 | jq -r '.aiTitle // empty' 2>/dev/null)
issue=""
[ -f "$state" ] && issue=$(awk -F'\t' '{t=$2; if (length(t)>40) t=substr(t,1,39) "…"; print $1 (t!="" ? " " t : "")}' "$state")

parts=()
[ -n "$issue" ] && parts+=("$issue")
[ -n "$topic" ] && parts+=("$topic")
[ ${#parts[@]} -eq 0 ] && parts+=("${cwd##*/}")
label=$(IFS='|'; echo "${parts[*]}"); label=${label//|/ · }
[ "$event" = "SessionEnd" ] && label="${cwd##*/}"

# Find the session's terminal: walk up from the hook to the first ancestor with a tty.
pid=$PPID
while [ "${pid:-0}" -gt 1 ]; do
  tty=$(ps -o tty= -p "$pid" 2>/dev/null | tr -d ' ')
  if [ -n "$tty" ] && [ "$tty" != "?" ]; then
    bell=""; case "$event" in Stop|Notification) bell=$'\a';; esac   # Ghostty: 🔔 + border on this split
    printf '\e]0;%s\a%s' "$label" "$bell" >"/dev/$tty" 2>/dev/null
    break
  fi
  pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
done
exit 0
