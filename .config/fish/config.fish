# Plugins are listed in fish_plugins.  Install fisher and them with:
#   curl -sL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source && fisher update

alias vim='nvim'

if not status is-interactive
    return
end

# Suppress the intro messages
set -g fish_greeting

# Prompt (pure-fish/pure)
set -g pure_symbol_prompt '~>'
set -g pure_color_primary 1e95fd
set -g pure_color_info cyan
set -g pure_color_mute 9e9e9e
set -g pure_color_success green
set -g pure_color_danger red
set -g pure_color_warning yellow

# Color theme: the second color is for terminals without RGB colors.
set -g fish_color_autosuggestion 1bc8c8 yellow
set -g fish_color_command f820ff purple
set -g fish_color_comment cc6666 red
set -g fish_color_cwd ff13ff yellow
set -g fish_color_cwd_root ff6666 red
set -g fish_color_end 66ff66 green
set -g fish_color_error red --bold
set -g fish_color_escape 1e95fd cyan
set -g fish_color_history_current 1e95fd cyan
set -g fish_color_host c0c0c0 normal
set -g fish_color_normal 6c6c6c normal
set -g fish_color_operator 1e95fd cyan
set -g fish_color_param 00afff cyan
set -g fish_color_quote f820ff brown
set -g fish_color_redirection 6c6c6c normal
set -g fish_color_search_match --background=purple
set -g fish_color_selection --background=purple
set -g fish_color_user 66ff66 green
set -g fish_color_valid_path --underline
set -g fish_pager_color_completion 6c6c6c normal
set -g fish_pager_color_description 555 yellow
set -g fish_pager_color_prefix 00afff cyan
set -g fish_pager_color_progress 00afff cyan
