# Ghostty pane tints for zsh: each new pane/window gets a random colour tint over the Mocha background (#11111b),
# so windows are easy to tell apart and work can be grouped by colour. OSC 11 sets the pane background; inside the
# tmux session ai-os-term-shell wraps each Ghostty window in (AI_OS_GHOSTTY=1), tmux's pane style does.
#   tint            pick another random tint
#   tint <name>     red peach yellow green teal blue mauve pink   (e.g. tint green for one project)
#   tint off        plain background
#   tint list       show the names
# Sourced from ~/.zshrc. Fish has its own (subtler, per-tty) version: config/fish/conf.d/ghostty_pane_tint.fish.
[[ -o interactive && ( $TERM == xterm-ghostty || ( -n $TMUX && $AI_OS_GHOSTTY == 1 ) ) ]] || return 0

typeset -gA __ai_os_tints=(
  red f38ba8 peach fab387 yellow f9e2af green a6e3a1
  teal 94e2d5 blue 89b4fa mauve cba6f7 pink f5c2e7
)
__ai_os_tint_pct=14   # share of the accent mixed into the background

__ai_os_mix() {   # __ai_os_mix <rrggbb base> <rrggbb accent> <percent>
  local out="" i x y
  for i in 1 3 5; do
    x=$(( 16#${1[i,i+1]} )); y=$(( 16#${2[i,i+1]} ))
    out+=$(printf '%02x' $(( (x * (100 - $3) + y * $3 + 50) / 100 )))
  done
  print -rn -- $out
}

__ai_os_bg() {   # set this pane's background
  if [[ -n $TMUX ]]; then tmux select-pane -t "$TMUX_PANE" -P "bg=#$1"; else printf '\e]11;#%s\a' $1; fi
}

tint() {
  local base=11111b name=${1:-}
  case $name in
    list) print -l ${(ko)__ai_os_tints}; return ;;
    off)  __ai_os_bg $base; return ;;
    "")   local names=(${(k)__ai_os_tints}); name=${names[RANDOM % ${#names} + 1]} ;;
  esac
  [[ -n ${__ai_os_tints[$name]} ]] || { print -u2 "tint: unknown colour '$name' (tint list)"; return 1; }
  __ai_os_bg $(__ai_os_mix $base ${__ai_os_tints[$name]} $__ai_os_tint_pct)
  typeset -g AI_OS_TINT=$name
}

tint
