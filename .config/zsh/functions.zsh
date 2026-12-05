# Use clipboard for yank
x-yank () {
    CUTBUFFER=$(xclip -selection clipboard -o -b </dev/null)
    zle yank
}
zle -N x-yank
bindkey "^y" x-yank

# For tennis
# https://github.com/gurgeous/tennis
rtab() {
    grep -v '^#' "$1" | tennis -d tab "${@:2}";
}

# Minimal Neovim
unalias nvim 2>/dev/null
nvim() {
  local pipe=$HOME/.cache/nvim/server.pipe
  local -a opts=(-V0 -n --noplugin -u $HOME/.config/nvim/init.vim)
  [[ -e $pipe ]] || opts+=(--listen $pipe)
  command nvim "${opts[@]}" "$@"
}
