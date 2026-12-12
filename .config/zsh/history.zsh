HISTFILE=$HOME/.zsh-history
HISTSIZE=10000
SAVEHIST=10000
setopt inc_append_history

export HISTORY_IGNORE="(cd|pwd|l[sal]|rm|mv|shutdown|exit|rmdir)"
