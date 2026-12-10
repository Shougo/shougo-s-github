#!/usr/bin/env bash
#
# Set up shougo-s-github on a new machine.
# Idempotent: installed packages and existing links are skipped.
#
#   ./setup/install.sh                   # everything
#   SKIP_PACKAGES=1 ./setup/install.sh   # skip package installation
#   SKIP_SYSTEM=1 ./setup/install.sh     # skip system files (setup/root)
#   SKIP_BUILD=1 ./setup/install.sh      # skip building ntw and dtty
#
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SETUP="$REPO/setup"
STAMP="$(date +%Y%m%d-%H%M%S)"

# For testing: install system files under DESTDIR, run without sudo.
DESTDIR="${DESTDIR:-}"
SUDO="${SUDO-sudo}"

# Versions needed to build libghostty-vt for dtty. libghostty-vt fails to
# build with any other minor version of Zig. Keep these in sync with the
# dtty README.
ZIG_VERSION="${ZIG_VERSION:-0.17.1}"
GHOSTTY_VT_REF="${GHOSTTY_VT_REF:-vt-1.0.2}"
ZIG_DIR="$HOME/.local/opt/zig-$ZIG_VERSION"
GHOSTTY_VT_PREFIX="$HOME/.local/libghostty-vt"
NTW_SRC="${NTW_SRC:-$HOME/work/ntw}"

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
  link "$REPO/.zshenv" "$HOME/.zshenv"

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

# --- 7. Zig ---------------------------------------------------------------------
# dtty needs libghostty-vt, which builds only with one minor version of
# Zig ($ZIG_VERSION). The zig package may be another version, so the
# official tarball is unpacked into $ZIG_DIR (not added to PATH).
# zig_path prints the zig binary to use, or nothing.
zig_path() {
  if command -v zig >/dev/null &&
    [ "$(zig version)" = "$ZIG_VERSION" ]; then
    command -v zig
  elif [ -x "$ZIG_DIR/zig" ]; then
    printf '%s\n' "$ZIG_DIR/zig"
  fi
}

install_zig() {
  [ -n "$(zig_path)" ] && return
  local tool
  for tool in curl jq sha256sum tar; do
    command -v "$tool" >/dev/null ||
      { warn "$tool not found; skipping Zig $ZIG_VERSION"; return; }
  done

  log "Installing Zig $ZIG_VERSION into $ZIG_DIR"
  local arch info url sum tmp
  arch="$(uname -m)-linux"
  if ! info="$(curl -fsSL https://ziglang.org/download/index.json |
    jq -er --arg v "$ZIG_VERSION" --arg a "$arch" \
      '.[$v][$a] | .tarball + " " + .shasum')"; then
    warn "Zig $ZIG_VERSION for $arch not found in the download index"
    return
  fi
  read -r url sum <<<"$info"

  tmp="$(mktemp -d)"
  if curl -fsSL -o "$tmp/zig.tar.xz" "$url" &&
    printf '%s  %s\n' "$sum" "$tmp/zig.tar.xz" | sha256sum -c --quiet; then
    mkdir -p "$tmp/zig" "$(dirname "$ZIG_DIR")"
    tar -xJf "$tmp/zig.tar.xz" -C "$tmp/zig" --strip-components=1
    mv "$tmp/zig" "$ZIG_DIR"
  else
    warn "Failed to download or verify $url"
  fi
  rm -rf "$tmp"
}

# --- 8. ntw and dtty ------------------------------------------------------------
# Both are built from source. ntw is installed into /usr/local/bin and its
# session file into /usr/share/wayland-sessions, because the login manager
# does not read ~/go/bin. dtty goes to ~/go/bin/dtty, the path that
# .config/ntw/init starts.
build_ntw() {
  command -v go >/dev/null || { warn "go not found; skipping ntw"; return; }
  if [ -d "$NTW_SRC/.git" ]; then
    git -C "$NTW_SRC" pull --ff-only --quiet
  else
    log "Cloning ntw into $NTW_SRC"
    git clone --quiet https://github.com/Shougo/ntw "$NTW_SRC"
  fi
  (cd "$NTW_SRC" && go build && go build ./cmd/ntwctl) ||
    { warn "Failed to build ntw"; return; }

  local src dst
  for src in ntw ntwctl contrib/ntw.desktop; do
    case "$src" in
      *.desktop) dst="$DESTDIR/usr/share/wayland-sessions/${src##*/}" ;;
      *) dst="$DESTDIR/usr/local/bin/$src" ;;
    esac
    cmp -s "$NTW_SRC/$src" "$dst" && continue
    case "$src" in
      *.desktop) $SUDO install -D -m 644 "$NTW_SRC/$src" "$dst" ;;
      *) $SUDO install -D -m 755 "$NTW_SRC/$src" "$dst" ;;
    esac
    log "Installed: ${dst#"$DESTDIR"}"
  done
}

build_dtty() {
  command -v go >/dev/null || { warn "go not found; skipping dtty"; return; }
  local pc="$GHOSTTY_VT_PREFIX/lib/pkgconfig"

  # libghostty-vt is built once; delete $GHOSTTY_VT_PREFIX to rebuild it.
  if [ ! -f "$pc/libghostty-vt.pc" ]; then
    local zig tmp
    zig="$(zig_path)"
    if [ -z "$zig" ]; then
      warn "Zig $ZIG_VERSION not found; skipping libghostty-vt and dtty"
      return
    fi
    log "Building libghostty-vt $GHOSTTY_VT_REF (this takes a while)"
    tmp="$(mktemp -d)"
    if ! git clone --quiet --depth 1 --branch "$GHOSTTY_VT_REF" \
      https://github.com/ghostty-org/ghostty "$tmp/ghostty" ||
      ! (cd "$tmp/ghostty" && "$zig" build -Demit-lib-vt \
        -Doptimize=ReleaseFast --prefix "$GHOSTTY_VT_PREFIX"); then
      warn "Failed to build libghostty-vt"
      rm -rf "$tmp"
      return
    fi
    rm -rf "$tmp"
    if [ ! -f "$pc/libghostty-vt.pc" ]; then
      warn "libghostty-vt.pc not found under $pc; skipping dtty"
      return
    fi
  fi

  # libghostty-vt is linked statically, so PKG_CONFIG_PATH is only needed
  # while building.
  log "Installing dtty with go install"
  PKG_CONFIG_PATH="$pc${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}" \
    go install github.com/Shougo/dtty/cmd/dtty@latest ||
    warn "Failed to build dtty"
}

# --- 9. Login shell -------------------------------------------------------------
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
  if [ "${SKIP_BUILD:-0}" != 1 ]; then
    install_zig
    build_ntw
    build_dtty
  fi
  set_login_shell
  log "Done"
}

main "$@"
