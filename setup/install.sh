#!/usr/bin/env bash
#
# Set up shougo-s-github on a new machine.
# Idempotent: installed packages and existing links are skipped.
#
#   ./setup/install.sh                   # everything
#   SKIP_PACKAGES=1 ./setup/install.sh   # links etc. only, no packages
#
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SETUP="$REPO/setup"
STAMP="$(date +%Y%m%d-%H%M%S)"

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }

# Print package names, without comments and blank lines.
read_list() {
  sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e '/^$/d' "$1"
}

# Make $2 a symlink to $1.
# Does nothing if it already is. Anything else at $2 is moved to
# $2.bak.<timestamp> first.
link() {
  local src="$1" dst="$2"
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    return
  fi
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    warn "Backup: $dst -> $dst.bak.$STAMP"
    mv "$dst" "$dst.bak.$STAMP"
  fi
  mkdir -p "$(dirname "$dst")"
  ln -s "$src" "$dst"
  log "Link: $dst -> $src"
}

# --- 1. Packages ----------------------------------------------------------------
install_packages() {
  log "Installing packages with pacman"
  read_list "$SETUP/packages.txt" | sudo pacman -S --needed --noconfirm -

  local aur
  aur="$(read_list "$SETUP/aur.txt")"
  [ -z "$aur" ] && return
  if command -v paru >/dev/null; then
    log "Installing AUR packages with paru"
    printf '%s\n' "$aur" | paru -S --needed -
  elif command -v yay >/dev/null; then
    log "Installing AUR packages with yay"
    printf '%s\n' "$aur" | yay -S --needed -
  else
    warn "Neither paru nor yay found; skipping AUR packages:"
    printf '%s\n' "$aur" | sed 's/^/   /' >&2
  fi
}

# --- 2. Dotfile links -----------------------------------------------------------
link_dotfiles() {
  log "Linking dotfiles into the home directory"

  # Files directly under $HOME
  local f
  for f in .zshenv .Xresources .gtkrc-2.0.mine .goneovim; do
    [ -e "$REPO/$f" ] && link "$REPO/$f" "$HOME/$f"
  done

  # Link each directory under ~/.config (not ~/.config itself)
  local d
  for d in "$REPO"/.config/*/; do
    d="${d%/}"
    link "$d" "$HOME/.config/$(basename "$d")"
  done

  # Vim reads ~/.vim/vimrc, Neovim reads ~/.config/nvim/init.vim
  link "$REPO/vim" "$HOME/.vim"
  link "$REPO/vim" "$HOME/.config/nvim"
}

# --- 3. zsh plugins -------------------------------------------------------------
install_zsh_plugins() {
  log "Fetching zsh plugins into ~/.zsh"
  local dir="$HOME/.zsh"
  mkdir -p "$dir"

  local name url
  while read -r name url; do
    if [ -d "$dir/$name/.git" ]; then
      git -C "$dir/$name" pull --ff-only --quiet
    else
      git clone --depth 1 --quiet "$url" "$dir/$name"
      log "Fetched: $name"
    fi
  done <<'EOF'
fast-syntax-highlighting https://github.com/zdharma-continuum/fast-syntax-highlighting
git-prompt.zsh https://github.com/woefe/git-prompt.zsh
zsh-autosuggestions https://github.com/zsh-users/zsh-autosuggestions
EOF
}

# --- 4. Go tools ----------------------------------------------------------------
install_go_tools() {
  command -v go >/dev/null || { warn "go not found; skipping"; return; }
  log "Installing ng with go install"
  go install github.com/Shougo/ng@latest
}

# --- 5. Login shell -------------------------------------------------------------
set_login_shell() {
  local zsh_path
  zsh_path="$(command -v zsh || true)"
  [ -z "$zsh_path" ] && return
  [ "$(getent passwd "$USER" | cut -d: -f7)" = "$zsh_path" ] && return
  warn "Login shell is still $(getent passwd "$USER" | cut -d: -f7)."
  warn "To switch to zsh: chsh -s $zsh_path"
}

main() {
  if [ "${SKIP_PACKAGES:-0}" != 1 ]; then
    install_packages
  fi
  link_dotfiles
  install_zsh_plugins
  install_go_tools
  set_login_shell
  log "Done"
}

main "$@"
