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
