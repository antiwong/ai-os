# Catppuccin Mocha colours for the powerlevel10k lean prompt, layered over ~/.p10k.zsh (wizard output, not in git).
# Sourced from ~/.zshrc after ~/.p10k.zsh. Only colours and the prompt symbol change; segments stay as configured.
[[ -n ${POWERLEVEL9K_MODE+x} ]] || return 0
typeset -g POWERLEVEL9K_DIR_FOREGROUND='#89b4fa'               # blue
typeset -g POWERLEVEL9K_DIR_SHORTENED_FOREGROUND='#7f849c'     # overlay1
typeset -g POWERLEVEL9K_DIR_ANCHOR_FOREGROUND='#b4befe'        # lavender
typeset -g POWERLEVEL9K_DIR_ANCHOR_BOLD=true
typeset -g POWERLEVEL9K_VCS_VISUAL_IDENTIFIER_COLOR='#a6e3a1'
typeset -g POWERLEVEL9K_VCS_LOADING_VISUAL_IDENTIFIER_COLOR='#6c7086'
typeset -g POWERLEVEL9K_VCS_CLEAN_FOREGROUND='#a6e3a1'         # green
typeset -g POWERLEVEL9K_VCS_UNTRACKED_FOREGROUND='#94e2d5'     # teal
typeset -g POWERLEVEL9K_VCS_MODIFIED_FOREGROUND='#f9e2af'      # yellow
typeset -g POWERLEVEL9K_STATUS_OK_FOREGROUND='#a6e3a1'
typeset -g POWERLEVEL9K_STATUS_OK_PIPE_FOREGROUND='#a6e3a1'
typeset -g POWERLEVEL9K_STATUS_ERROR_FOREGROUND='#f38ba8'      # red
typeset -g POWERLEVEL9K_STATUS_ERROR_SIGNAL_FOREGROUND='#f38ba8'
typeset -g POWERLEVEL9K_STATUS_ERROR_PIPE_FOREGROUND='#f38ba8'
typeset -g POWERLEVEL9K_COMMAND_EXECUTION_TIME_FOREGROUND='#fab387'  # peach
typeset -g POWERLEVEL9K_BACKGROUND_JOBS_FOREGROUND='#cba6f7'
typeset -g POWERLEVEL9K_RULER_FOREGROUND='#45475a'
typeset -g POWERLEVEL9K_MULTILINE_FIRST_PROMPT_GAP_FOREGROUND='#45475a'
typeset -g POWERLEVEL9K_PROMPT_CHAR_OK_{VIINS,VICMD,VIVIS,VIOWR}_FOREGROUND='#cba6f7'    # mauve, the theme accent
typeset -g POWERLEVEL9K_PROMPT_CHAR_ERROR_{VIINS,VICMD,VIVIS,VIOWR}_FOREGROUND='#f38ba8'
typeset -g POWERLEVEL9K_PROMPT_CHAR_{OK,ERROR}_VIINS_CONTENT_EXPANSION='❯'
typeset -g POWERLEVEL9K_PROMPT_CHAR_{OK,ERROR}_VICMD_CONTENT_EXPANSION='❮'
# mark each prompt (OSC 133) so tmux can jump between prompts: Ctrl+Shift+Up/Down (tmux.conf)
typeset -g POWERLEVEL9K_TERM_SHELL_INTEGRATION=true
return 0
