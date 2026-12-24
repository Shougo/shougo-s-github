$VI_MODE = False
$COMPLETIONS_CONFIRM = False
$IGNOREEOF = True
$INDENT = "    "
$HISTCONTROL = "ignoredups"
$XONSH_AUTOPAIR = True
$AUTO_CD = True
$AUTO_PUSHD = True
$SUPPRESS_BRANCH_TIMEOUT_MESSAGE = True

# Note: Too slow
$UPDATE_COMPLETIONS_ON_KEYPRESS = False

$XONSH_COLOR_STYLE = 'default'
$XONSH_STYLE_OVERRIDES['auto-suggestion'] = 'ansigray'
$XONSH_STYLE_OVERRIDES['completion-menu'] = 'bg:ansigray ansiblack'
$PROMPT = "{INTENSE_RED}{user}{INTENSE_GREEN}@{INTENSE_BLUE}{hostname}{INTENSE_YELLOW} [ {cwd} ] {branch_color}{curr_branch}\n{WHITE}% "
$LS_COLORS="di=01;34:ln=01;35:so=01;32:ex=01;31:bd=46;34:cd=43;34:su=41;30:sg=46;30:tw=42;30:ow=43;30"

# {branch_color} is red if the repository is dirty; count untracked files too.
$VC_GIT_INCLUDE_UNTRACKED = True

# Optional: xpip install xontrib-readable-traceback
# -s: no warning if it is not installed
xontrib load -s readable-traceback
$READABLE_TRACE_STRIP_PATH_ENV = True
$READABLE_TRACE_REVERSE = True
$XONSH_SHOW_TRACEBACK = True
