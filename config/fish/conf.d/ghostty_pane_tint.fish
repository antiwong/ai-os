# Give every Ghostty pane/tab a very subtle background tint so splits are easy to tell apart.
# Use the Mocha palette from Ghostty's config, independent of the desktop theme.
# The pane's tty selects its tint. OSC 11 sets the pane background.
status is-interactive; or return
test "$TERM" = xterm-ghostty; or return

function __ai_os_mix --argument-names a b pct
    set -l out
    for i in 1 3 5
        set -l x (math "0x"(string sub -s $i -l 2 $a))
        set -l y (math "0x"(string sub -s $i -l 2 $b))
        set out $out (printf '%02x' (math -s0 "round($x * (100 - $pct) / 100 + $y * $pct / 100)"))
    end
    string join '' $out
end

set -l base 11111b
set -l accent cba6f7
set -l accent2 b4befe
set -l text cdd6f4

set -l tints $base \
    (__ai_os_mix $base $accent 7) \
    (__ai_os_mix $base $accent2 7) \
    (__ai_os_mix $base $accent 12) \
    (__ai_os_mix $base $accent2 12) \
    (__ai_os_mix $base $text 5)

set -l key (tty 2>/dev/null; or echo $fish_pid)
set -l idx (math (printf '%s' $key | cksum | string split ' ')[1] % (count $tints) + 1)
printf '\e]11;#%s\a' $tints[$idx]
functions -e __ai_os_mix
