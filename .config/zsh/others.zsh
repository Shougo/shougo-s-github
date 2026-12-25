# ============================================================================
# Terminal Title Configuration
# ============================================================================

# Set terminal title (works with modern terminals and multiplexers)
case "${TERM}" in
  kterm*|xterm*|st*|rxvt*|alacritty|screen*|tmux*)
    precmd() {
      printf '\033]0;%s@%s:%s\007' "${USER:-unknown}" "${HOST%%.*}" "${PWD:-.}"
    }
    ;;
esac

# ============================================================================
# Mise Version Manager
# ============================================================================

# https://github.com/jdxcode/mise
if [ -x "$HOME/.local/bin/mise" ]; then
    local mise_cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/mise.cache"
    local mise_bin="$HOME/.local/bin/mise"

    # Create cache directory
    mkdir -p "$(dirname "$mise_cache")" 2>/dev/null

    # Regenerate cache if missing or mise binary is newer
    if [ ! -f "$mise_cache" ] || [ "$mise_bin" -nt "$mise_cache" ]; then
        # Write to a temporary file: a failure must not leave an empty cache,
        # which would be used from the next start.
        if "$mise_bin" activate zsh > "$mise_cache.$$" 2>/dev/null; then
            mv -f "$mise_cache.$$" "$mise_cache"
            zcompile "$mise_cache" 2>/dev/null || true
        else
            rm -f "$mise_cache.$$"
            echo "Warning: mise activation failed" >&2
        fi
    fi

    # Load cache if available
    if [ -f "$mise_cache" ]; then
        source "$mise_cache"
    fi
fi

# ============================================================================
# Profiling (enable in init.zsh with: zmodload zsh/zprof)
# ============================================================================

# Display profiling results if profiling is enabled
if (( ${+functions[zprof]} )); then
    zprof
fi

# ============================================================================
# OSC 7 cwd support
# ============================================================================

# Percent-encode each byte that is not allowed in the path of a URL.
function __osc7_cwd() {
  setopt local_options extended_glob no_multibyte
  local MATCH MBEGIN MEND
  printf '\033]7;file://%s%s\033\\' "${HOST}" \
    "${PWD//(#m)[^a-zA-Z0-9\/._~-]/%${(l:2::0:)$(( [##16] #MATCH ))}}"
}
precmd_functions+=(__osc7_cwd)
