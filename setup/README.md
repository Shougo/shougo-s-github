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

In `packages.txt` and `aur.txt`, write one package per line.
Text after `#` and blank lines are ignored.

## Usage

```sh
git clone https://github.com/Shougo/shougo-s-github ~/work/shougo-s-github
cd ~/work/shougo-s-github
./setup/install.sh
```

To skip package installation and only link dotfiles, fetch zsh plugins
and install Go tools:

```sh
SKIP_PACKAGES=1 ./setup/install.sh
```

The script is idempotent. Run it again after editing `packages.txt` or
adding a directory under `.config/`.

## What install.sh does

1. **Packages**
   - Installs `packages.txt` with `sudo pacman -S --needed --noconfirm`.
     Installed packages are skipped.
   - Installs `aur.txt` with `paru` or `yay` if one of them exists.
     Otherwise it prints the package names and skips them.
2. **Dotfile links**
   - `.zshenv`, `.Xresources`, `.gtkrc-2.0.mine`, `.goneovim` are linked
     into `$HOME`.
   - Each directory under `.config/` is linked into `~/.config/`
     (`~/.config` itself is not a link).
   - `vim/` is linked to both `~/.vim` (Vim) and `~/.config/nvim`
     (Neovim).
   - If something else already exists at a destination, it is moved to
     `<destination>.bak.<timestamp>` before the link is created.
     Existing correct links are left untouched.
3. **zsh plugins**
   - Clones the plugins loaded by `.config/zsh/plugins.zsh` into `~/.zsh/`:
     - `fast-syntax-highlighting` (zdharma-continuum/fast-syntax-highlighting)
     - `git-prompt.zsh` (woefe/git-prompt.zsh)
     - `zsh-autosuggestions` (zsh-users/zsh-autosuggestions)
   - Already cloned plugins are updated with `git pull --ff-only`.
4. **Go tools**
   - Installs `ng` with `go install github.com/Shougo/ng@latest`.
   - Skipped if `go` is not installed.
5. **Login shell**
   - Does not change the login shell. If it is not zsh, it prints the
     `chsh` command to run.

## Maintenance

- When adding a package, add it to `packages.txt` (or `aur.txt` if it is
  only in the AUR) and run the script again.
- When a package moves from the AUR to the official repositories, move
  it from `aur.txt` to `packages.txt`.
- When adding a zsh plugin to `.config/zsh/plugins.zsh`, add the same
  plugin to the list in `install_zsh_plugins` in `install.sh`.
- If the lists drift too far from the actual configuration, regenerate
  them from the current contents of this repository (for example the
  `exec` lines in `.config/sway/config`).

## Not covered

System files under `/etc` are not managed by this script, for example:

- greetd and tuigreet (`/etc/greetd/config.toml`)
- PAM for gnome-keyring (`/etc/pam.d/greetd`)
- VT keymap, font and colors (`/etc/vconsole.conf`, `/etc/vtrgb`,
  `vt-colors.service`)
- Rescue session (`/usr/local/share/wayland-sessions/rescue.desktop`)

Set these up by hand.
