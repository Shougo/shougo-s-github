// Command goda-term is a configuration of goda-term.vim: put it in
// ~/.vim/goda-term (Neovim: stdpath('config') .. '/goda-term') and build it
// with goda_term#build().
package main

import (
	"fmt"
	"runtime"

	"github.com/Shougo/goda-term-ui-shell.vim/ext/ui/shell"
	"github.com/Shougo/goda-term-ui-terminal.vim/ext/ui/terminal"
	"github.com/Shougo/goda-term.vim/term"
)

func main() {
	prompt := `\w*% \?`
	if runtime.GOOS == "windows" {
		prompt = `\f\+>`
	}

	b := term.New()

	var fgs, bgs []string
	for i := range 16 {
		fgs = append(fgs, fmt.Sprintf("TerminalFG%d", i))
		bgs = append(bgs, fmt.Sprintf("TerminalBG%d", i))
	}

	const userPrompt = "'| ' .. fnamemodify(getcwd(), ':~') .. GodaShellGitStatus()"

	b.AddUI(shell.New(shell.Params{
		Aliases: map[string]string{"ls": "ls --color"},
		ANSIColorHighlights: shell.ANSIColorHighlights{
			Bgs:       bgs,
			Fgs:       fgs,
			Bold:      "Bold",
			Italic:    "Italic",
			Underline: "Underlined",
		},
		NoSaveHistoryCommands: []string{"history"},
		UserPrompt:            userPrompt,
		ShellHistoryPath:      "~/.cache/goda-term-shell-history",
		// The same as SAVEHIST of zsh (default: 500).
		ShellHistoryMax: 10000,
	}))
	b.AddUI(terminal.New(terminal.Params{
		Command:          []string{"zsh"},
		PromptPattern:    prompt,
		ShellIntegration: true,
	}))

	b.Main()
}
