#!/usr/bin/env bash
# ccstatusline custom-command: the bd issue this session claimed (state written by term-title.sh).
sid=$(jq -r '.session_id // empty')
f="${XDG_RUNTIME_DIR:-/tmp}/claude-term-title/$sid"
[ -n "$sid" ] && [ -f "$f" ] || exit 0
awk -F'\t' '{t=$2; if (length(t)>30) t=substr(t,1,29) "…"; print "◆ " $1 (t!="" ? " " t : "")}' "$f"
