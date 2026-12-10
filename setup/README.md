# setup

Scripts to set up this repository on a fresh Arch-based machine
(Arch Linux, CachyOS, Manjaro, ...).

No extra tools are required: everything is plain shell and text files.

## Files

| File          | Purpose                                                    |
| ------------- | ---------------------------------------------------------- |
| `install.sh`  | Installs packages, links dotfiles and fetches zsh plugins  |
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
```

The script is idempotent. Run it again after editing `packages.txt` or
adding a directory under `.config/`.

## What install.sh does

1. **Packages**
   - Installs `packages.txt` with `sudo pacman -S --needed --noconfirm`.
     Installed packages are skipped.
   - Installs `aur.txt` with `paru` or `yay` if one of them exists.
     Otherwise it prints the package names and skips them.
2. **System files** (`setup/root/`)
   - Each file under `setup/root/` is copied to the same path under `/`
     with `sudo install`. Files are copied, not linked, because they are
     read at boot when `$HOME` may not be available yet.
   - Identical files are skipped. A different existing file is copied to
     `<file>.bak.<timestamp>` first.
   - Enables `vt-colors.service`.
   - Current contents (console only):

     | File | Purpose |
     | ---- | ------- |
     | `/etc/vconsole.conf` | Console keymap and font (`ter-v22b`, from `terminus-font`) |
     | `/usr/local/share/kbd/keymaps/personal.map` | US keymap with Caps Lock as Control |
     | `/etc/vtrgb` | Console color palette (same colors as ghostty) |
     | `/etc/systemd/system/vt-colors.service` | Applies `/etc/vtrgb` with `setvtrgb` at boot |

   - For a dry run into a scratch directory:
     `DESTDIR=/tmp/root SUDO= SKIP_PACKAGES=1 ./setup/install.sh`
3. **Generated fonts**
   - Courier 10 Pitch is shipped as Type 1 (`xorg-fonts-type1`), which
     GTK4/Pango cannot use. The four styles are converted with
     `fontforge` to `~/.local/share/fonts/Courier10PitchOT-*.otf`
     (family name `Courier 10 Pitch OT`), then `fc-cache` is run.
   - Skipped if the four files already exist or `fontforge` is missing.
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
   - Clones the plugins loaded by `.config/zsh/plugins.zsh` into `~/.zsh/`:
     - `fast-syntax-highlighting` (zdharma-continuum/fast-syntax-highlighting)
     - `git-prompt.zsh` (woefe/git-prompt.zsh)
     - `zsh-autosuggestions` (zsh-users/zsh-autosuggestions)
   - Already cloned plugins are updated with `git pull --ff-only`.
6. **Go tools**
   - Installs `ng` with `go install github.com/Shougo/ng/cmd/ng@latest`.
   - Skipped if `go` is not installed.
7. **Login shell**
   - Does not change the login shell. If it is not zsh, it prints the
     `chsh` command to run.

## Maintenance

- When adding a package, add it to `packages.txt` (or `aur.txt` if it is
  only in the AUR) and run the script again.
- When a package moves from the AUR to the official repositories, move
  it from `aur.txt` to `packages.txt`.
- When adding a system file, put it under `setup/root/` at its target
  path (for example `setup/root/etc/foo.conf` for `/etc/foo.conf`).
- When adding a zsh plugin to `.config/zsh/plugins.zsh`, add the same
  plugin to the list in `install_zsh_plugins` in `install.sh`.
- If the lists drift too far from the actual configuration, regenerate
  them from the current contents of this repository (for example the
  `spawn` lines in `.config/ntw/init` and the `exec` lines in
  `.config/sway/config`).

## Not covered

These are set up by hand, after `install.sh` has installed the packages.

### ntw and dtty

ntw (the window manager) and dtty (the terminal) are built from source.
Their build dependencies are in `packages.txt`. `.config/ntw/init` starts
dtty as `~/go/bin/dtty`.

1. ntw. The login manager does not read `~/go/bin`, so ntw is installed
   into `/usr/local/bin`, and its session file into
   `/usr/share/wayland-sessions/`:

   ```sh
   git clone https://github.com/Shougo/ntw ~/work/ntw
   cd ~/work/ntw
   go build && go build ./cmd/ntwctl
   sudo install -m 755 ntw ntwctl /usr/local/bin/
   sudo install -m 644 contrib/ntw.desktop /usr/share/wayland-sessions/
   ```

   `~/.config/ntw` is already linked by `install.sh`.
   To update: `git pull` and repeat the last three commands.

2. libghostty-vt (once). dtty needs it, and it must be built with
   Zig 0.17.x. Check `zig version`; if the `zig` package is another
   version, use the 0.17.x tarball from https://ziglang.org/download/.

   ```sh
   git clone --depth 1 --branch vt-1.0.2 https://github.com/ghostty-org/ghostty ~/work/ghostty
   cd ~/work/ghostty
   zig build -Demit-lib-vt -Doptimize=ReleaseFast --prefix "$HOME/.local/libghostty-vt"
   ```

3. dtty. libghostty-vt is linked statically, so the variable is only
   needed while building:

   ```sh
   PKG_CONFIG_PATH="$HOME/.local/libghostty-vt/lib/pkgconfig" \
     go install github.com/Shougo/dtty/cmd/dtty@latest
   ```

   Run the same command to update.

The exact versions (Zig, the libghostty-vt tag) follow the READMEs of
ntw and dtty. Check them there if a build fails.

### Login manager: emptty

emptty is a login manager that runs on a VT (TTY 7 by default). It
replaces greetd and tuigreet.

1. Edit `/etc/emptty/conf` (installed by the `emptty` package). Only
   these lines differ from the defaults:

   ```sh
   TTY_NUMBER=7
   # Preselects the user name at the prompt.
   DEFAULT_USER=<user name>
   # The systemd user bus already exists; ntw init passes its environment
   # to it with dbus-update-activation-environment.
   DBUS_LAUNCH=false
   ```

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
   sudo systemctl disable greetd.service   # or the current one
   sudo systemctl enable emptty.service
   ```

   Reboot, or switch from a VT that is not TTY 7:
   `sudo systemctl stop greetd.service && sudo systemctl start emptty.service`.

5. Check: emptty appears on TTY 7. The session list shows ntw, sway,
   i3 and the rescue session. After logging in to ntw, `journalctl -t ntw`
   shows the log of ntw.

If emptty does not start, log in on another VT (Ctrl+Alt+F2) and read
`journalctl -b -u emptty` and `/var/log/emptty/7.log`.
