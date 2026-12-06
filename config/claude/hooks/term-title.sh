#!/usr/bin/env bash
# Sets the terminal (Ghostty tab) title for a Claude Code session:
#   "<bd-id> <bd title> · <Claude's topic>"   or just the topic / project name.
# Claude Code's own title is disabled (CLAUDE_CODE_DISABLE_TERMINAL_TITLE=1) so it does not overwrite this.
# The bd issue is tracked per session: set by `bd update <id> --claim` (or --status in_progress),
# cleared by `bd close <id>`.
# Inside tmux (ai-os-fleet / ai-os-agent) it also keeps the window option @claude_state
# (⚙ working, ⏳ waiting for you, ✅ done) for the status bar and `ai-os-fleet ls`.
set -u
in=$(cat)
j() { jq -r "$1 // empty" <<<"$in"; }

sid=$(j .session_id); [ -n "$sid" ] || exit 0
event=$(j .hook_event_name)
cwd=$(j .cwd); transcript=$(j .transcript_path)
state_dir="${XDG_RUNTIME_DIR:-/tmp}/claude-term-title"; mkdir -p "$state_dir"
state="$state_dir/$sid"

in_tmux=0; [ -n "${TMUX_PANE:-}" ] && command -v tmux >/dev/null && in_tmux=1
ntype=$(j .notification_type)
tstate() { [ "$in_tmux" = 1 ] || return 0
  if [ -n "$1" ]; then tmux set -w -t "$TMUX_PANE" @claude_state "$1"; else tmux set -wu -t "$TMUX_PANE" @claude_state; fi 2>/dev/null; }
# @claude_session (pane option): this pane's Claude session id, saved by ai-os-session for restore after login
if [ "$in_tmux" = 1 ]; then
  case "$event" in
    SessionStart|UserPromptSubmit) tmux set -p -t "$TMUX_PANE" @claude_session "$sid" 2>/dev/null;;
    SessionEnd) tmux set -pu -t "$TMUX_PANE" @claude_session 2>/dev/null;;
  esac
fi
case "$event" in
  SessionStart|UserPromptSubmit|PostToolUse) tstate "⚙";;
  Stop) tstate "✅";;
  Notification) [ "$ntype" = idle_prompt ] || tstate "⏳";;   # idle_prompt = still done, just idle
  SessionEnd) tstate "";;
esac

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

# Desktop notification (OSC 777) titled with this session's label, so parallel sessions are
# told apart. Ghostty sends it only when this split is unfocused; clicking it focuses the split.
# Claude Code's own generic one is off (preferredNotifChannel = notifications_disabled).
clean() { local s; s=$(tr -d '\000-\037\177'); s=${s//;/,}; printf '%s' "${s:0:$1}"; }   # ';' ends an OSC 777 field
notify=""
case "$event" in
  Notification) [ "$ntype" = idle_prompt ] || { body=$(j .message | clean 200); notify="⏳ $label"; };;   # idle_prompt repeats Stop's
  Stop) [ "$(j .stop_hook_active)" = "true" ] || {
          body=$(j .last_assistant_message | sed '/^[[:space:]]*$/d' | head -1 | sed 's/^[#*> -]*//; s/\*\*//g; s/`//g' | clean 160)
          notify="✅ $label"; };;
esac
ntitle=""; [ -n "$notify" ] && { ntitle=$(clean 80 <<<"$notify"); body=${body:-Done}; }
notify=""
if [ -n "$ntitle" ] && [ "$in_tmux" = 1 ]; then
  read -r sess visible < <(tmux display -p -t "$TMUX_PANE" '#S #{&&:#{session_attached},#{window_active}}' 2>/dev/null)
  if [ "${visible:-0}" = 1 ]; then
    # on screen in an attached client: pass OSC 777 through tmux, Ghostty decides by focus
    notify=$(printf '\ePtmux;\e\e]777;notify;%s;%s\a\e\\' "$ntitle" "$body")
  else
    # background window or detached session: notify directly; a click selects the window and
    # focuses the Ghostty window showing the session (title ends in " · <session>"), or opens one
    pane=$TMUX_PANE
    setsid bash -c '
      a=$(notify-send -a "Claude Code" -h string:desktop-entry:com.mitchellh.ghostty -A default=Open --wait -- "$1" "$2")
      [ "$a" = default ] || exit 0
      tmux select-window -t "$3"
      if [ "$(tmux display -p -t "$3" "#{session_attached}")" -gt 0 ]; then
        ai-os-hypr focus-title ".* · $4\$"
      else ghostty -e tmux attach -t "$4"; fi' _ "$ntitle" "$body" "$pane" "$sess" </dev/null >/dev/null 2>&1 &
  fi
elif [ -n "$ntitle" ]; then
  notify=$(printf '\e]777;notify;%s;%s\a' "$ntitle" "$body")
fi

# Find the session's terminal: walk up from the hook to the first ancestor with a tty.
pid=$PPID
while [ "${pid:-0}" -gt 1 ]; do
  tty=$(ps -o tty= -p "$pid" 2>/dev/null | tr -d ' ')
  if [ -n "$tty" ] && [ "$tty" != "?" ]; then
    bell=""; case "$event" in Stop|Notification) bell=$'\a';; esac   # Ghostty: 🔔 + border on this split
    printf '\e]0;%s\a%s%s' "$label" "$bell" "$notify" >"/dev/$tty" 2>/dev/null
    break
  fi
  pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
done
exit 0
