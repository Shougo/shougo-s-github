// Command goda-term is a configuration of goda-term.vim: put it in
// ~/.vim/goda-term (Neovim: stdpath('config') .. '/goda-term') and build it
// with goda_term#build().
package main

import (
	"context"
	"fmt"
	"runtime"

	"github.com/Shougo/goda-term-ui-shell.vim/ext/ui/shell"
	"github.com/Shougo/goda-term-ui-terminal.vim/ext/ui/terminal"
	"github.com/Shougo/goda-term.vim/term"
	"github.com/Shougo/goda.vim/sdk"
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
		Builtins: map[string]shell.Builtin{
			"vimcall": func(
				ctx context.Context,
				h sdk.Host,
				a shell.BuiltinArgs,
			) (shell.BuiltinResult, error) {
				if len(a.Args) == 0 {
					return shell.BuiltinResult{
						Errors: []string{"vimcall: no function"},
						Code:   2,
					}, nil
				}

				v, err := h.Call(ctx, a.Args[0], toAny(a.Args[1:])...)
				if err != nil {
					return shell.BuiltinResult{}, err
				}

				return shell.BuiltinResult{
					Output: []string{fmt.Sprint(v)},
				}, nil
			},
		},
		BuiltinCompletions: map[string][]string{
			"vimcall": {"function", ""},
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

// toAny is ss as []any, the args of h.Call.
func toAny(ss []string) []any {
	args := make([]any, len(ss))
	for i, s := range ss {
		args[i] = s
	}
	return args
}
