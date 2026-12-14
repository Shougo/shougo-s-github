# Plugins cloned into $PLUGIN_DIR.
#
# Missing plugins are cloned when zsh starts.  This file is sourced before
# completion.zsh so that zsh-completions is in fpath before compinit.
#
#   zsh_plugin_update    # update all plugins (git pull) and clone new ones
#
# setup/install.sh runs zsh_plugin_update too, so this is the only list.

: "${PLUGIN_DIR:=$HOME/.zsh}"

typeset -gA ZSH_PLUGINS=(
  fast-syntax-highlighting https://github.com/zdharma-continuum/fast-syntax-highlighting
  git-prompt.zsh           https://github.com/woefe/git-prompt.zsh
  zsh-autosuggestions      https://github.com/zsh-users/zsh-autosuggestions
  zsh-completions          https://github.com/zsh-users/zsh-completions
)

# Clone the plugins that are not in $PLUGIN_DIR yet.
zsh_plugin_install() {
  local name dir
  (( $+commands[git] )) || return 0
  for name in ${(ok)ZSH_PLUGINS}; do
    dir="$PLUGIN_DIR/$name"
    [[ -d $dir ]] && continue
    print -u2 "zsh plugin: cloning $name"
    git clone --depth 1 --quiet -- "$ZSH_PLUGINS[$name]" "$dir" ||
      print -u2 "zsh plugin: failed to clone $name"
  done
}

# Update the cloned plugins, then clone the missing ones.
zsh_plugin_update() {
  local name dir ret=0
  if (( ! $+commands[git] )); then
    print -u2 "zsh plugin: git not found"
    return 1
  fi
  for name in ${(ok)ZSH_PLUGINS}; do
    dir="$PLUGIN_DIR/$name"
    [[ -d $dir/.git ]] || continue
    print "zsh plugin: updating $name"
    if ! git -C "$dir" pull --ff-only --quiet; then
      print -u2 "zsh plugin: failed to update $name"
      ret=1
    fi
  done
  zsh_plugin_install
  return ret
}

zsh_plugin_install
