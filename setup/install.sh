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
ZIG_MINOR="0.17"
GHOSTTY_VT_REF="${GHOSTTY_VT_REF:-vt-1.1.0}"
GHOSTTY_VT_PREFIX="$HOME/.local/libghostty-vt"
NTW_SRC="${NTW_SRC:-$HOME/work/ntw}"

# VT that runs kmscon instead of getty.
KMSCON_TTY="tty5"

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
  # Packages that this distribution does not have yet (luciole on Manjaro)
  # are skipped with a warning; otherwise pacman would install nothing.
  # Groups such as base-devel are not in "pacman -Slq", so they are added.
  local known want missing
  known="$({ pacman -Slq; pacman -Sg | cut -d' ' -f1; } | sort -u)"
  want="$(read_list "$SETUP/packages.txt" | sed 's/[[:space:]].*//' | sort -u)"
  missing="$(comm -23 <(printf '%s\n' "$want") <(printf '%s\n' "$known"))"
  if [ -n "$missing" ]; then
    warn "Not in the pacman repositories; skipping:"
    printf '%s\n' "$missing" | sed 's/^/   /' >&2
  fi
  comm -12 <(printf '%s\n' "$want") <(printf '%s\n' "$known") |
    sudo pacman -S --needed --noconfirm -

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
  local src rel dst mode changed=0
  while IFS= read -r -d '' src; do
    rel="${src#"$SETUP/root/"}"
    dst="$DESTDIR/$rel"
    case "$rel" in
      # wrdp's operator guide asks for 0640 (root only).
      etc/wrdp/wrdp.ini) mode=640 ;;
      *) mode=644 ;;
    esac
    if [ -f "$dst" ] && $SUDO cmp -s "$src" "$dst"; then
      continue
    fi
    if [ -e "$dst" ]; then
      warn "Backup: $dst -> $dst.bak.$STAMP"
      $SUDO cp -a "$dst" "$dst.bak.$STAMP"
    fi
    $SUDO install -D -m "$mode" "$src" "$dst"
    log "Installed: /$rel"
    changed=1
  done < <(find "$SETUP/root" -type f -print0 | sort -z)

  # Enable the services on a real system only.
  if [ -z "$DESTDIR" ]; then
    [ "$changed" = 1 ] && $SUDO systemctl daemon-reload
    $SUDO systemctl enable --quiet vt-colors.service
    # kmscon (packages.txt) on TTY 5, configured by /etc/kmscon/kmscon.conf.
    if systemctl cat kmsconvt@.service >/dev/null 2>&1; then
      $SUDO systemctl enable --quiet "kmsconvt@$KMSCON_TTY.service"
    else
      warn "kmsconvt@.service not found (install kmscon); skipping"
    fi
  fi
}

# --- 3. Generated fonts ---------------------------------------------------------
# Courier 10 Pitch ships as Type 1 (xorg-fonts-type1), which GTK4/Pango
# cannot use. Convert it to OpenType as "Courier 10 Pitch OT".
# The fonts are also copied to /usr/local/share/fonts, because kmscon runs
# as root and does not read ~/.local/share/fonts.
COURIER_OT_FILES=(Courier10PitchOT-{Roman,Bold,Italic,BoldItalic}.otf)

install_fonts() {
  generate_fonts
  if [ "${SKIP_SYSTEM:-0}" != 1 ]; then
    install_system_fonts
  fi
}

generate_fonts() {
  local out="$HOME/.local/share/fonts"
  local f missing=0
  for f in "${COURIER_OT_FILES[@]}"; do
    [ -f "$out/$f" ] || missing=1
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
' "$src" "$out" || warn "Failed to convert $src"
  done
  fc-cache -f "$out"
}

install_system_fonts() {
  local src="$HOME/.local/share/fonts"
  local dst="$DESTDIR/usr/local/share/fonts"
  local f changed=0
  for f in "${COURIER_OT_FILES[@]}"; do
    [ -f "$src/$f" ] || continue
    cmp -s "$src/$f" "$dst/$f" && continue
    $SUDO install -D -m 644 "$src/$f" "$dst/$f"
    log "Installed: /usr/local/share/fonts/$f"
    changed=1
  done
  if [ "$changed" = 1 ] && [ -z "$DESTDIR" ]; then
    $SUDO fc-cache -f /usr/local/share/fonts
  fi
}

# --- 4. Dotfile links -----------------------------------------------------------
# .zshrc only sources .config/zsh/init.zsh.  An existing ~/.zshrc may hold
# settings of this machine, so it is never replaced.
link_zshrc() {
  local dst="$HOME/.zshrc"
  if [ ! -e "$dst" ] && [ ! -L "$dst" ]; then
    link "$REPO/.zshrc" "$dst"
  elif ! grep -qs 'zsh/init\.zsh' "$dst"; then
    warn "$dst exists and does not source ~/.config/zsh/init.zsh; left as it is"
  fi
}

link_dotfiles() {
  log "Linking dotfiles into the home directory"

  # Files directly under $HOME
  link "$REPO/.zshenv" "$HOME/.zshenv"
  link_zshrc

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
  # The list lives in .config/zsh/plugin-manager.zsh (ZSH_PLUGINS).
  log "Fetching zsh plugins into ~/.zsh"
  if ! command -v zsh >/dev/null; then
    log "zsh not found; skipping zsh plugins"
    return 0
  fi
  mkdir -p "$HOME/.zsh"
  PLUGIN_DIR="$HOME/.zsh" zsh -fc \
    'source "$1" && zsh_plugin_update' zsh \
    "$REPO/.config/zsh/plugin-manager.zsh" ||
    warn "Failed to update some zsh plugins"
}

# --- 6. Default file manager ----------------------------------------------------
# luciole (packages.txt) opens directories (inode/directory in
# ~/.config/mimeapps.list) and answers org.freedesktop.FileManager1 ("Show in
# folder" in browsers and other applications). The luciole package selects
# neither. mimeapps.list is changed with xdg-mime, not linked from this
# repository, because applications write their own entries into it.
FILE_MANAGER_DESKTOP="dev.noctalia.luciole.desktop"
FILE_MANAGER_DBUS="dev.noctalia.luciole.FileManager1.service"

set_file_manager() {
  if ! command -v xdg-mime >/dev/null; then
    warn "xdg-mime not found; skipping file manager"
    return
  fi
  local data="${XDG_DATA_HOME:-$HOME/.local/share}" dir found=""
  for dir in "$data" /usr/local/share /usr/share; do
    if [ -f "$dir/applications/$FILE_MANAGER_DESKTOP" ]; then
      found="$dir"
      break
    fi
  done
  if [ -z "$found" ]; then
    warn "$FILE_MANAGER_DESKTOP not found; skipping file manager"
    return
  fi

  local mime=inode/directory
  if [ "$(xdg-mime query default "$mime")" != "$FILE_MANAGER_DESKTOP" ]; then
    xdg-mime default "$FILE_MANAGER_DESKTOP" "$mime"
    log "Default file manager: $FILE_MANAGER_DESKTOP"
  fi

  # A file in ~/.local/share/dbus-1/services takes precedence over the
  # services of other file managers in the system directories.
  local svc="$found/dbus-1/services/$FILE_MANAGER_DBUS"
  if [ -f "$svc" ]; then
    link "$svc" "$data/dbus-1/services/org.freedesktop.FileManager1.service"
  fi
}

# --- 7. Go tools ----------------------------------------------------------------
# Print the GOAMD64 value for this machine: "local" (Go 1.28 and later pick
# the highest level of the CPU themselves), or else the highest x86-64 level
# that ld.so reports as supported. Prints nothing if it cannot be detected.
detect_goamd64() {
  local minor ldso
  [ "$(uname -m)" = x86_64 ] || return 0
  minor="$(go env GOVERSION | sed -n 's/^go1\.\([0-9]*\).*/\1/p')"
  if [ -n "$minor" ] && [ "$minor" -ge 28 ]; then
    echo local
    return
  fi
  for ldso in /lib64/ld-linux-x86-64.so.2 /lib/ld-linux-x86-64.so.2; do
    [ -x "$ldso" ] || continue
    "$ldso" --help 2>/dev/null |
      sed -n 's/^ *x86-64-\(v[1-4]\) (supported.*/\1/p' | sort -r | head -n 1
    return
  done
  return 0
}

# Build Go programs for this CPU. The value is written with "go env -w"
# (~/.config/go/env), not in the shared shell files, because this
# repository is also used on machines with older CPUs.
set_goamd64() {
  command -v go >/dev/null || return 0
  local want have
  want="$(detect_goamd64)"
  [ -z "$want" ] && return
  # Ignore GOAMD64 from the environment: only the go env file is changed.
  have="$(env -u GOAMD64 go env GOAMD64)"
  [ "$have" = "$want" ] && return
  env -u GOAMD64 go env -w GOAMD64="$want"
  log "GOAMD64: $have -> $want"
}

# gopls: goda-cmp and the LSP client of Neovim.  goimports: format on save
# (vim/rc/ft.vim).
GO_TOOLS=(
  github.com/Shougo/ng/cmd/ng
  golang.org/x/tools/gopls
  golang.org/x/tools/cmd/goimports
)

install_go_tools() {
  command -v go >/dev/null || { warn "go not found; skipping"; return; }
  local pkg name
  for pkg in "${GO_TOOLS[@]}"; do
    name="${pkg##*/}"
    log "Installing $name with go install"
    go install "$pkg@latest" || warn "Failed to install $name"
  done
}

# --- 8. ntw and dtty ------------------------------------------------------------
# Both are built from source. ntw is installed into /usr/local/bin and its
# session file into /usr/share/wayland-sessions, because the login manager
# does not read ~/go/bin. dtty goes to ~/go/bin/dtty, the path that
# .config/ntw/init starts.
build_ntw() {
  command -v go >/dev/null || { warn "go not found; skipping ntw"; return; }
  if [ -d "$NTW_SRC/.git" ]; then
    # Local commits in the checkout or no network must not stop the rest of
    # the script.
    git -C "$NTW_SRC" pull --ff-only --quiet ||
      warn "Failed to update $NTW_SRC; building it as it is"
  else
    log "Cloning ntw into $NTW_SRC"
    git clone --quiet https://github.com/Shougo/ntw "$NTW_SRC" ||
      { warn "Failed to clone ntw"; return; }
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
    local tmp
    if ! command -v zig >/dev/null; then
      warn "zig not found; skipping libghostty-vt and dtty"
      return
    fi
    case "$(zig version)" in
      "$ZIG_MINOR".*) ;;
      *)
        warn "zig $(zig version) found, $ZIG_MINOR.x needed; skipping dtty"
        return
        ;;
    esac
    log "Building libghostty-vt $GHOSTTY_VT_REF (this takes a while)"
    tmp="$(mktemp -d)"
    if ! git clone --quiet --depth 1 --branch "$GHOSTTY_VT_REF" \
      https://github.com/ghostty-org/ghostty "$tmp/ghostty" ||
      ! (cd "$tmp/ghostty" && zig build -Demit-lib-vt \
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
  set_file_manager
  set_goamd64
  install_go_tools
  if [ "${SKIP_BUILD:-0}" != 1 ]; then
    build_ntw
    build_dtty
  fi
  log "Done"
}

main "$@"
