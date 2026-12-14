# ============================================================================
# Zsh Plugin Manager
# ============================================================================

# Ensure PLUGIN_DIR is available (set in init.zsh)
: "${PLUGIN_DIR:=$HOME/.zsh}"

# ============================================================================
# Plugin Loading Functions
# ============================================================================

# Helper function to safely load plugins
load_plugin() {
  local plugin_name="$1"
  local plugin_file="$2"

  if [ ! -f "$plugin_file" ]; then
    echo "Warning: Plugin not found: $plugin_name ($plugin_file)" >&2
    return 1
  fi

  if ! source "$plugin_file" 2>/dev/null; then
    echo "Warning: Failed to load plugin: $plugin_name" >&2
    return 1
  fi

  echo "Loaded: $plugin_name" >&2
}

# ============================================================================
# Plugins
# ============================================================================

# --- git-prompt.zsh ---
# Provides git status information for prompt
if [ -f "${PLUGIN_DIR}/git-prompt.zsh/git-prompt.zsh" ]; then
  if source "${PLUGIN_DIR}/git-prompt.zsh/git-prompt.zsh" 2>/dev/null; then
    # Optional: Configure git prompt appearance
    # export ZSH_THEME_GIT_PROMPT_PREFIX=" %B%F{blue}["
    # export ZSH_THEME_GIT_PROMPT_SUFFIX="]%f%b"
    # export ZSH_THEME_GIT_PROMPT_DIRTY=" %F{red}●%f"
    # export ZSH_THEME_GIT_PROMPT_CLEAN=" %F{green}✓%f"
  else
    echo "Warning: Failed to load git-prompt.zsh" >&2
  fi
fi

# --- Deferred plugins ---
# fast-syntax-highlighting and zsh-autosuggestions only wrap zle widgets,
# so they are loaded after the first prompt is drawn.  zle calls the
# handler of a readable fd as soon as it waits for input, and /dev/null is
# always readable.  This takes about a third of the startup time off the
# first prompt.  git-prompt.zsh is loaded above because the first prompt
# calls gitprompt.
_zsh_load_deferred_plugins() {
  local fd=$1
  zle -F $fd
  exec {fd}<&-
  unfunction _zsh_load_deferred_plugins

  # Sourced inside this function: the plugins declare their globals with
  # typeset -g, so they are not made local here.
  local f="${PLUGIN_DIR}/fast-syntax-highlighting/fast-syntax-highlighting.plugin.zsh"
  if [[ -f $f ]]; then
    source "$f" 2>/dev/null ||
      echo "Warning: Failed to load fast-syntax-highlighting" >&2
  fi

  f="${PLUGIN_DIR}/zsh-autosuggestions/zsh-autosuggestions.zsh"
  if [[ -f $f ]]; then
    if source "$f" 2>/dev/null &&
        (( ${+functions[_zsh_autosuggest_start]} )); then
      # The precmd hook that binds the widgets has already run for this
      # prompt, so bind them now.
      _zsh_autosuggest_start
    else
      echo "Warning: Failed to load zsh-autosuggestions" >&2
    fi
  fi
}

# Configuration for zsh-autosuggestions (read when it is loaded).
# Highlight style (terminal dependent)
: "${ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE:=fg=#666666,bg=#2c2c2c}"
export ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE
# Strategy: use history first, then completion
export ZSH_AUTOSUGGEST_STRATEGY=(history completion)

() {
  local fd
  exec {fd}</dev/null
  zle -F $fd _zsh_load_deferred_plugins
}

# ============================================================================
# Plugin Management Notes
# ============================================================================

# The plugins are listed in plugin-manager.zsh (ZSH_PLUGINS).  Missing ones
# are cloned when zsh starts.  Update them with zsh_plugin_update.
