#---- Environment variables ------------#
export FCEDIT=nvim
export PAGER=less
export BROWSER='firefox'
export SHELL=zsh
export MANPAGER='nvim --clean +Man\!'
export UNZIP='-I utf8 -O cp932'
export LANG=en_US.UTF-8

PATH_ENTRIES=(
  "$HOME/bin"
  "$HOME/.local/bin"
  "${GOPATH:-$HOME/go}/bin"
  "$HOME/.cargo/bin"
  "$HOME/.deno/bin"
  "/usr/local/bin"
  "$PATH"
)
# Join with ":" without touching IFS.  IFS=" " broke compdump: the
# autoload line in .zcompdump became empty and printed every function.
PATH="${(j.:.)PATH_ENTRIES}"
typeset -U path   # drop duplicate entries
export PATH

export XDG_CONFIG_HOME=$HOME/.config

export MOCWORD_DATA=$HOME/Downloads/mocword.sqlite
