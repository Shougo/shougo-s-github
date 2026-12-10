#!/usr/bin/env bash
#
# Set up shougo-s-github on a new machine.
# Idempotent: installed packages and existing links are skipped.
#
#   ./setup/install.sh                   # everything
#   SKIP_PACKAGES=1 ./setup/install.sh   # skip package installation
#   SKIP_SYSTEM=1 ./setup/install.sh     # skip system files (setup/root)
#
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SETUP="$REPO/setup"
STAMP="$(date +%Y%m%d-%H%M%S)"

# For testing: install system files under DESTDIR, run without sudo.
DESTDIR="${DESTDIR:-}"
SUDO="${SUDO-sudo}"

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }

# Print package names, without comments and blank lines.
read_list() {
  sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e '/^$/d' "$1"
}

# Make $2 a symlink to $1.
# Does nothing if it already points to $1 (compared after resolving, so
# "dir" and "dir/" are the same). Anything else at $2 is moved to
# $2.bak.<timestamp> first.
link() {
  local src="$1" dst="$2"
  if [ -L "$dst" ] && [ "$(readlink -f "$dst")" = "$(readlink -f "$src")" ]; then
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

# --- 2. System files ------------------------------------------------------------
# Files under setup/root are copied (not linked) to the same path under /.
# They are read at boot, before $HOME may be available, so links into the
# repository are not safe here.
install_system_files() {
  log "Installing system files from setup/root"
  local src rel dst changed=0
  while IFS= read -r -d '' src; do
    rel="${src#"$SETUP/root/"}"
    dst="$DESTDIR/$rel"
    if [ -f "$dst" ] && cmp -s "$src" "$dst"; then
      continue
    fi
    if [ -e "$dst" ]; then
      warn "Backup: $dst -> $dst.bak.$STAMP"
      $SUDO cp -a "$dst" "$dst.bak.$STAMP"
    fi
    $SUDO install -D -m 644 "$src" "$dst"
    log "Installed: /$rel"
    changed=1
  done < <(find "$SETUP/root" -type f -print0 | sort -z)

  # Enable the VT palette service on a real system only.
  if [ -z "$DESTDIR" ]; then
    [ "$changed" = 1 ] && $SUDO systemctl daemon-reload
    $SUDO systemctl enable --quiet vt-colors.service
  fi
}

# --- 3. Generated fonts ---------------------------------------------------------
# Courier 10 Pitch ships as Type 1 (xorg-fonts-type1), which GTK4/Pango
# cannot use. Convert it to OpenType as "Courier 10 Pitch OT".
install_fonts() {
  local out="$HOME/.local/share/fonts"
  local existing=(
    "$out"/Courier10PitchOT-{Roman,Bold,Italic,BoldItalic}.otf
  )
  local f missing=0
  for f in "${existing[@]}"; do
    [ -f "$f" ] || missing=1
  done
  if [ "$missing" = 0 ]; then
    return
  fi
  if ! command -v fontforge >/dev/null; then
    warn "fontforge not found; skipping Courier 10 Pitch OT"
    return
  fi

  log "Converting Courier 10 Pitch to OpenType"
  mkdir -p "$out"
  local src
  for src in /usr/share/fonts/Type1/c0{419,582,583,611}bt_.pfb; do
    if [ ! -f "$src" ]; then
      warn "Not found: $src (install xorg-fonts-type1)"
      continue
    fi
    fontforge -quiet -lang=py -c '
import fontforge, sys
f = fontforge.open(sys.argv[1])
style = f.fontname.split("-")[-1]
f.familyname = "Courier 10 Pitch OT"
f.fontname = "Courier10PitchOT-" + style
f.fullname = "Courier 10 Pitch OT " + style
f.generate(sys.argv[2] + "/" + f.fontname + ".otf")
' "$src" "$out"
  done
  fc-cache -f "$out"
}

# --- 4. Dotfile links -----------------------------------------------------------
link_dotfiles() {
  log "Linking dotfiles into the home directory"

  # Files directly under $HOME
  local f
  for f in .zshenv .gtkrc-2.0.mine .goneovim; do
    [ -e "$REPO/$f" ] && link "$REPO/$f" "$HOME/$f"
  done

  # Link each directory under ~/.config (not ~/.config itself).
  # Directories in FILE_LINKED_CONFIGS also hold machine-local state
  # (packages, history, variables), so only the files tracked here are
  # linked into a real directory.
  local FILE_LINKED_CONFIGS=" emacs fish "
  local d name f
  for d in "$REPO"/.config/*/; do
    d="${d%/}"
    name="$(basename "$d")"
    if [[ "$FILE_LINKED_CONFIGS" == *" $name "* ]]; then
      if [ -L "$HOME/.config/$name" ]; then
        warn "Backup: $HOME/.config/$name -> $HOME/.config/$name.bak.$STAMP"
        mv "$HOME/.config/$name" "$HOME/.config/$name.bak.$STAMP"
      fi
      while IFS= read -r -d '' f; do
        link "$f" "$HOME/.config/$name/${f#"$d/"}"
      done < <(find "$d" -type f -print0 | sort -z)
    else
      link "$d" "$HOME/.config/$name"
    fi
  done

  # Vim reads ~/.config/vim/vimrc (XDG, when ~/.vimrc and ~/.vim do not
  # exist), Neovim reads ~/.config/nvim/init.vim. ~/.vim is not used.
  link "$REPO/vim" "$HOME/.config/vim"
  link "$REPO/vim" "$HOME/.config/nvim"
}

# --- 5. zsh plugins -------------------------------------------------------------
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

# --- 6. Go tools ----------------------------------------------------------------
install_go_tools() {
  command -v go >/dev/null || { warn "go not found; skipping"; return; }
  log "Installing ng with go install"
  go install github.com/Shougo/ng/cmd/ng@latest
}

# --- 7. Login shell -------------------------------------------------------------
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
  if [ "${SKIP_SYSTEM:-0}" != 1 ]; then
    install_system_files
  fi
  install_fonts
  link_dotfiles
  install_zsh_plugins
  install_go_tools
  set_login_shell
  log "Done"
}

main "$@"
