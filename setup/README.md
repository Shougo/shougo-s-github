# setup

Scripts to set up this repository on a fresh Arch-based machine
(Arch Linux, CachyOS, Manjaro, ...).

No extra tools are required: everything is plain shell and text files.

## Files

| File          | Purpose                                                    |
| ------------- | ---------------------------------------------------------- |
| `install.sh`  | Installs packages, links dotfiles, builds ntw and dtty     |
| `packages.txt`| Packages installed with `pacman`                           |
| `aur.txt`     | Packages installed from the AUR (with `paru` or `yay`)     |
| `root/`       | System files copied to the same path under `/`             |

In `packages.txt` and `aur.txt`, write one package per line.
Text after `#` and blank lines are ignored.

## Usage

```sh
git clone https://github.com/Shougo/shougo-s-github ~/work/shougo-s-github
cd ~/work/shougo-s-github
./setup/install.sh
```

Parts can be skipped with environment variables:

```sh
SKIP_PACKAGES=1 ./setup/install.sh   # do not install packages
SKIP_SYSTEM=1 ./setup/install.sh     # do not touch files under /
SKIP_BUILD=1 ./setup/install.sh      # do not build ntw and dtty
```

The script is idempotent. Run it again after editing `packages.txt` or
adding a directory under `.config/`.

## New machine

sway is the bootstrap environment: it is available from the installer,
while ntw and dtty have to be built first. It stays installed as the
fallback session, with its config in `.config/sway`.

1. Install CachyOS and select sway as the desktop. This gives a working
   graphical session with the installer's login manager.
2. Log in to sway, clone this repository and run `./setup/install.sh`
   (see Usage). It installs the packages, links the dotfiles (including
   `.config/sway`), and builds ntw and dtty.
3. Set up emptty and switch the display manager to it
   ("Login manager: emptty" below).
4. Reboot and log in to ntw from emptty. sway and the rescue session
   remain in the session list.

## What install.sh does

1. **Packages**
   - Installs `packages.txt` with `sudo pacman -S --needed --noconfirm`.
     Installed packages are skipped.
   - Packages that are not in the pacman repositories of this
     distribution are skipped with a warning, so that one missing package
     does not stop the others. For example, `luciole` is in Arch but not
     yet in Manjaro; install `luciole-git` from the AUR there by hand.
   - Installs `aur.txt` with `paru` or `yay` if one of them exists.
     Otherwise it prints the package names and skips them.
2. **System files** (`setup/root/`)
   - Each file under `setup/root/` is copied to the same path under `/`
     with `sudo install`. Files are copied, not linked, because they are
     read at boot when `$HOME` may not be available yet.
   - Identical files are skipped. A different existing file is copied to
     `<file>.bak.<timestamp>` first.
   - Enables `vt-colors.service`, and `kmsconvt@tty5.service` if kmscon is
     installed (`KMSCON_TTY` in `install.sh`). kmscon then runs on TTY 5
     (Ctrl+Alt+F5) instead of getty.
   - Current contents (console only):

     | File | Purpose |
     | ---- | ------- |
     | `/etc/vconsole.conf` | Console keymap and font (`ter-v22b`, from `terminus-font`) |
     | `/usr/local/share/kbd/keymaps/personal.map` | US keymap with Caps Lock as Control |
     | `/etc/vtrgb` | Console color palette (same colors as ghostty) |
     | `/etc/systemd/system/vt-colors.service` | Applies `/etc/vtrgb` with `setvtrgb` at boot |
     | `/etc/kmscon/kmscon.conf` | kmscon font (`Courier 10 Pitch OT`, Pango), palette, Caps Lock as Control |
     | `/etc/vtium/vtium.conf` | vtium: the kmscon settings above, with the font set `shougo` at 10 pt |
     | `/etc/vtium/fonts/shougo.vtfrit` | vtium font set: Courier 10 Pitch OT (Roman, by path), DejaVu Sans Mono, VL Gothic, Noto Sans Mono CJK JP |

   - vtium (AUR `vtium`) is being tried and is not installed or enabled by
     this script. Its config files above do nothing until it is installed.
     Installing the package gives vtium every free VT; give it one VT only:
     `sudo vtium console disable --all`,
     `sudo vtium console enable --direct 3`,
     `sudo systemctl start vtium@tty3.service`.
     vtium renders only fonts listed in `/etc/vtium/batch.conf`, and its
     family search does not open inactive files, so `activate --needed`
     misses fonts whose file name differs from the family (Courier 10 Pitch
     OT, Noto Sans Mono CJK JP). Activate the files by path, then check
     with `vtium check-config`:
     `vtium config activate /usr/local/share/fonts/Courier10PitchOT-*.otf
     /usr/share/fonts/TTF/DejaVuSansMono*.ttf
     /usr/share/fonts/TTF/VL-Gothic-Regular.ttf
     /usr/share/fonts/noto-cjk/NotoSansCJK-Regular.ttc --install`.

   - For a dry run into a scratch directory:
     `DESTDIR=/tmp/root SUDO= SKIP_PACKAGES=1 ./setup/install.sh`
3. **Generated fonts**
   - Courier 10 Pitch is shipped as Type 1 (`xorg-fonts-type1`), which
     GTK4/Pango cannot use. The four styles are converted with
     `fontforge` to `~/.local/share/fonts/Courier10PitchOT-*.otf`
     (family name `Courier 10 Pitch OT`), then `fc-cache` is run.
   - Skipped if the four files already exist or `fontforge` is missing.
   - The four files are also copied to `/usr/local/share/fonts` (then
     `sudo fc-cache` is run), because kmscon runs as root and does not
     read `~/.local/share/fonts`. Identical files are skipped; skipped
     with `SKIP_SYSTEM=1`.
4. **Dotfile links**
   - `.zshenv` is linked
     into `$HOME`.
   - Each directory under `.config/` is linked into `~/.config/`
     (`~/.config` itself is not a link).
   - Exception: `emacs` and `fish` keep machine-local state next to their
     config (`elpa/`, `straight/`, `fish_variables`, `functions/`, ...).
     For these, `~/.config/<name>` stays a real directory and only the
     files tracked in this repository are linked into it. The list is
     `FILE_LINKED_CONFIGS` in `install.sh`.
   - `vim/` is linked to both `~/.config/vim` (Vim) and `~/.config/nvim`
     (Neovim). `~/.vim` is not created: Vim reads `~/.config/vim/vimrc`
     only when `~/.vimrc` and `~/.vim` do not exist.
   - If something else already exists at a destination, it is moved to
     `<destination>.bak.<timestamp>` before the link is created.
     Existing links that already point to the same place are left
     untouched.
5. **zsh plugins**
   - Runs `zsh_plugin_update` from `.config/zsh/plugin-manager.zsh`,
     which clones the plugins in `ZSH_PLUGINS` into `~/.zsh/`:
     - `fast-syntax-highlighting` (zdharma-continuum/fast-syntax-highlighting)
     - `git-prompt.zsh` (woefe/git-prompt.zsh)
     - `zsh-autosuggestions` (zsh-users/zsh-autosuggestions)
     - `zsh-completions` (zsh-users/zsh-completions; added to `fpath`)
   - Already cloned plugins are updated with `git pull --ff-only`.
   - zsh also clones missing plugins when it starts, so a machine
     without this script (e.g. Ubuntu) gets them too.
6. **Default file manager**
   - Makes luciole (noctalia-dev/luciole, from `packages.txt`) the handler
     of `inode/directory` with
     `xdg-mime default dev.noctalia.luciole.desktop inode/directory`
     (written to `~/.config/mimeapps.list`). The luciole package does not
     do this itself. `mimeapps.list` is not linked from this repository,
     because applications add their own entries to it.
   - Links luciole's `dev.noctalia.luciole.FileManager1.service` to
     `~/.local/share/dbus-1/services/org.freedesktop.FileManager1.service`,
     so "Show in folder" in browsers and other applications opens
     luciole even if another file manager is installed.
   - Skipped if `xdg-mime` or the luciole desktop file is missing.
7. **Go tools**
   - Sets `GOAMD64` for this machine with `go env -w` (written to
     `~/.config/go/env`): `local` with Go 1.28 or later, otherwise the
     highest x86-64 level that `ld.so --help` reports as supported. It is
     not set in the shell files, because the same files are used on
     machines with older CPUs.
   - Installs `ng` with `go install github.com/Shougo/ng/cmd/ng@latest`.
   - Skipped if `go` is not installed.
8. **ntw and dtty** (skipped with `SKIP_BUILD=1`)
   - ntw: cloned into `~/work/ntw` (or `git pull --ff-only` if it is
     already there) and built with `go build`. `ntw` and `ntwctl` are
     copied to `/usr/local/bin`, `ntw.desktop` to
     `/usr/share/wayland-sessions`, because the login manager does not
     read `~/go/bin`. Identical files are skipped.
   - libghostty-vt: built once from the ghostty tag `GHOSTTY_VT_REF`
     (`vt-1.0.2`) into `~/.local/libghostty-vt` with `zig` from
     `packages.txt`. This takes a while. Delete that directory to build
     it again. It builds only with one minor version of Zig
     (`ZIG_MINOR`, 0.17); with another version, libghostty-vt and dtty
     are skipped with a warning.
   - dtty: `go install github.com/Shougo/dtty/cmd/dtty@latest`, which
     puts it at `~/go/bin/dtty`, the path `.config/ntw/init` starts.
     libghostty-vt is linked statically, so `PKG_CONFIG_PATH` is set only
     while building.
   - Keep `ZIG_MINOR` and `GHOSTTY_VT_REF` in sync with the dtty README.

## Maintenance

- When adding a package, add it to `packages.txt` (or `aur.txt` if it is
  only in the AUR) and run the script again.
- When a package moves from the AUR to the official repositories, move
  it from `aur.txt` to `packages.txt`.
- When adding a system file, put it under `setup/root/` at its target
  path (for example `setup/root/etc/foo.conf` for `/etc/foo.conf`).
- When adding a zsh plugin, add it to `ZSH_PLUGINS` in
  `.config/zsh/plugin-manager.zsh` and load it in `.config/zsh/plugins.zsh`.
- If the lists drift too far from the actual configuration, regenerate
  them from the current contents of this repository (for example the
  `spawn` lines in `.config/ntw/init` and the `exec` lines in
  `.config/sway/config`).

## Not covered

These are set up by hand, after `install.sh` has run (so that emptty is
installed and ntw is in `/usr/local/bin`).

### Login manager: emptty

emptty is a login manager that runs on a VT (TTY 7 by default). It
replaces the login manager that the installer set up.

1. Edit `/etc/emptty/conf` (installed by the `emptty` package). Only
   these lines differ from the defaults:

   ```sh
   # The default, set explicitly: kmscon uses TTY 5, so they do not clash.
   TTY_NUMBER=7
   # Preselects the user name at the prompt. AUTOLOGIN stays false, so the
   # password is still asked.
   DEFAULT_USER=<user name>
   # The systemd user bus already exists; ntw init passes its environment
   # to it with dbus-update-activation-environment.
   DBUS_LAUNCH=false
   # Lists the sessions one per line instead of on a single line.
   VERTICAL_SELECTION=true
   ```

   The other active lines in the packaged file (`SWITCH_TTY=true`,
   `PRINT_ISSUE=true`, `PRINT_MOTD=true`, `AUTOLOGIN=false`,
   `XINITRC_LAUNCH=false`, `IDENTIFY_ENVS=false`) are left as they are.

   Sessions are read from `/usr/share/wayland-sessions/` (ntw, sway),
   `/usr/share/xsessions/` (i3, if installed) and `/etc/emptty/custom-sessions/`
   (the rescue session below). `WAYLAND_SESSIONS_PATH` takes one
   directory only, so do not put session files in
   `/usr/local/share/wayland-sessions/`.

2. Check `/etc/pam.d/emptty` (installed by the package). It must
   contain these lines, so that gnome-keyring is unlocked at login:

   ```
   -auth           optional        pam_gnome_keyring.so
   -session        optional        pam_gnome_keyring.so auto_start
   ```

3. Rescue session: a terminal in cage, for when ntw or the dotfiles are
   broken. Create `/etc/emptty/custom-sessions/rescue.desktop`:

   ```ini
   [Desktop Entry]
   Name=Rescue (cage + ghostty)
   Exec=cage -- ghostty
   Environment=wayland
   ```

   `Environment=wayland` is required: without it emptty starts the
   session as Xorg.

4. Switch the display manager service. emptty.service is installed as
   `display-manager.service`, so the old one must be disabled first:

   ```sh
   systemctl status display-manager.service   # shows the current one
   sudo systemctl disable <current>.service
   sudo systemctl enable emptty.service
   ```

   Reboot, or switch from a VT that is not TTY 7:
   `sudo systemctl stop <current>.service && sudo systemctl start emptty.service`.

5. Check: emptty appears on TTY 7. The session list shows ntw, sway,
   i3 and the rescue session. After logging in to ntw, `journalctl -t ntw`
   shows the log of ntw.

If emptty does not start, log in on another VT (Ctrl+Alt+F2) and read
`journalctl -b -u emptty` and `/var/log/emptty/7.log`.
