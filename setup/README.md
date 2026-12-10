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
   - `.zshenv`, `.gtkrc-2.0.mine`, `.goneovim` are linked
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
  `exec` lines in `.config/sway/config`).

## Not covered

Set these up by hand:

- Login manager: greetd and tuigreet (`/etc/greetd/config.toml`), PAM for
  gnome-keyring (`/etc/pam.d/greetd`), and switching the enabled display
  manager service
- Rescue session (`/usr/local/share/wayland-sessions/rescue.desktop`)
