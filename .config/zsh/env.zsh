# Environment variables

# Load .zshenv
local zshenv_file="${ZDOTDIR:-$HOME}/.zshenv"
[ -f "$zshenv_file" ] && source "$zshenv_file"

# NOTE: check "$GUISE_ADDRESS".
# It is set by "vim-guise".
if [ -z "$GUISE_ADDRESS" ]; then
  if type nvim >/dev/null 2>&1; then
    export EDITOR=nvim
  elif type vim >/dev/null 2>&1; then
    export EDITOR=vim
  elif type vi >/dev/null 2>&1; then
    export EDITOR=vi
  else
    export EDITOR=nano
  fi
fi

# Use the first UTF-8 locale that is installed.  Try each one in a local
# LC_ALL and read the codeset with zsh/langinfo instead of running
# "locale -a", which forks two processes on every startup.
zmodload zsh/langinfo
() {
  local LC_ALL lang
  for lang in en_US.UTF-8 C.UTF-8; do
    LC_ALL=C          # reset first: a failed setlocale keeps the old locale
    LC_ALL=$lang
    if [[ $langinfo[CODESET] == UTF-8 ]]; then
      export LANG=$lang
      return
    fi
  done
  export LANG=C
}

umask 022

WORDCHARS='_-.[]~&!#$%^(){}<>'
export WORDCHARS


# Improved less option
less_options=(
  '--tabs=4'
  '--no-init'
  '--LONG-PROMPT'
  '--quit-if-one-screen'
  '--RAW-CONTROL-CHARS'
  '--chop-long-lines'
)
export LESS="${less_options[*]}"

# Print core files?
#unlimit
#limit core 0
#limit -s
#limit coredumpsize  0
