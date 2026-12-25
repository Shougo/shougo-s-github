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
  # --listen fails if the directory does not exist (new machine).
  [[ -d ${pipe:h} ]] || command mkdir -p -- ${pipe:h}
  if [[ ! -e $pipe ]]; then
    opts+=(--listen $pipe)
  elif [[ -S $pipe ]]; then
    zmodload zsh/net/socket
    if zsocket $pipe 2>/dev/null; then
      exec {REPLY}>&-
    else
      rm -f -- $pipe
      opts+=(--listen $pipe)
    fi
  fi
  command nvim "${opts[@]}" "$@"
}

# Replace ssh command to set $TERM
ssh() {
  case "$TERM" in
    xterm-ghostty|alacritty)
      TERM=xterm-256color command ssh "$@" ;;
    *)
      command ssh "$@" ;;
  esac
}

# Surf browser
surf() { env -u WAYLAND_DISPLAY GDK_BACKEND=x11 surf "$@" }
