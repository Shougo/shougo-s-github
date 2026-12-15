# Safe compinit wrapper + zstyle

# zsh-completions (cloned into $PLUGIN_DIR by plugin-manager.zsh).
# Added before compinit so that its functions are in the dump.
if [[ -d ${PLUGIN_DIR:-$HOME/.zsh}/zsh-completions/src ]]; then
  fpath=("${PLUGIN_DIR:-$HOME/.zsh}/zsh-completions/src" $fpath)
fi

# compinit -C reuses the dump without looking for new completion
# functions.  Remove the dump when a directory in $fpath is newer than it
# (e.g. a package added files to /usr/share/zsh/site-functions), so that
# compinit -C rebuilds it.
#
# compinit -C also skips the security check of $fpath (compaudit), which
# is slow.  Run it only when the dump is about to be rebuilt, which is
# when new completion functions would be read.
() {
  local dump="${ZDOTDIR:-$HOME}/.zcompdump" dir
  if [[ -f $dump ]]; then
    for dir in $fpath; do
      if [[ $dir -nt $dump ]]; then
        rm -f -- "$dump" "$dump.zwc"
        break
      fi
    done
  fi
  [[ -f $dump ]] && return 0

  autoload -Uz compaudit
  if [[ -n "$(compaudit 2>/dev/null)" ]]; then
    echo "compinit: insecure directories detected." \
      "Run: compaudit | xargs chmod g-w" >&2
  fi
}

autoload -Uz compinit
compinit -C 2>/dev/null || compinit 2>/dev/null || {
  echo "Warning: compinit initialization failed" >&2
}

# Compile the dump.  compinit sources it, and "source" reads the .zwc
# instead when it is newer, which is several times faster.
() {
  local dump="${ZDOTDIR:-$HOME}/.zcompdump"
  if [[ -f $dump && ( ! -f $dump.zwc || $dump -nt $dump.zwc ) ]]; then
    zcompile -- "$dump" 2>/dev/null
  fi
}

zstyle ':completion:*' group-name ''
zstyle ':completion:*:messages' format '%d'
zstyle ':completion:*:descriptions' format '%d'
zstyle ':completion:*:options' verbose yes
zstyle ':completion:*:values' verbose yes
zstyle ':completion:*:options' prefix-needed yes
zstyle ':completion:*:default' menu select=1
zstyle ':completion:*' menu select
zstyle ':completion:*' keep-prefix
zstyle ':completion:*' completer \
    _oldlist _complete _match _ignored _list _history _approximate

zstyle ':completion:*' matcher-list '' \
    'm:{a-z}={A-Z}' \
    'l:|=* r:|[.,_-]=* r:|=*' \
    'm:{a-z}={A-Z}' \
    'r:|=*'
zstyle ':completion:*:processes' command \
    "ps -u $USER -o pid,stat,%cpu,%mem,cputime,command"

# Use cache completion
# apt-get, dpkg (Debian), rpm (Redhat), urpmi (Mandrake), perl -M,
# bogofilter (zsh 4.2.1 >=), fink, mac_apps...
zstyle ':completion:*' use-cache true
zstyle ':completion:*' cache-path ~/.zsh/cache
