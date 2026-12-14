package main

import (
	"github.com/Shougo/goda-fi-ext/ext/column/filename"
	"github.com/Shougo/goda-fi-ext/ext/filter/converterhldir"
	"github.com/Shougo/goda-fi-ext/ext/filter/matcherfiles"
	"github.com/Shougo/goda-fi-ext/ext/filter/matcherhidden"
	"github.com/Shougo/goda-fi-ext/ext/filter/matcherrelative"
	"github.com/Shougo/goda-fi-ext/ext/filter/matchersubstring"
	"github.com/Shougo/goda-fi-ext/ext/filter/sorteralpha"
	"github.com/Shougo/goda-fi-ext/ext/filter/sortermtime"
	kindfile "github.com/Shougo/goda-fi-ext/ext/kind/file"
	"github.com/Shougo/goda-fi-ext/ext/kind/url"
	"github.com/Shougo/goda-fi-ext/ext/kind/word"
	"github.com/Shougo/goda-fi-ext/ext/source/app"
	"github.com/Shougo/goda-fi-ext/ext/source/buffer"
	"github.com/Shougo/goda-fi-ext/ext/source/file"
	"github.com/Shougo/goda-fi-ext/ext/source/fileexternal"
	"github.com/Shougo/goda-fi-ext/ext/source/fileold"
	"github.com/Shougo/goda-fi-ext/ext/source/filepoint"
	"github.com/Shougo/goda-fi-ext/ext/source/filerec"
	"github.com/Shougo/goda-fi-ext/ext/source/line"
	"github.com/Shougo/goda-fi-ext/ext/source/pathhistory"
	"github.com/Shougo/goda-fi-ext/ext/source/register"
	"github.com/Shougo/goda-fi-ext/ext/source/rg"
	"github.com/Shougo/goda-fi-ui-ff.vim/ui/ff"
	"github.com/Shougo/goda-fi-ui-filer.vim/ui/filer"
	"github.com/Shougo/goda-fi.vim/fi"
	"github.com/Shougo/goda-term.vim/ext/fi/shellhistory"
	"github.com/Shougo/goda-term.vim/ext/fi/termtab"
	"github.com/Shougo/junkfile.vim/ext/source/junkfile"
)

func main() {
	b := fi.New()

	b.AddUI(ff.New())
	b.AddUI(filer.New())

	b.AddSource(file.New(file.Params{}))
	b.AddSource(filerec.New(filerec.Params{}))
	b.AddSource(fileold.New())
	b.AddSource(app.New())
	b.AddSource(buffer.New())
	b.AddSource(filepoint.New())
	b.AddSource(line.New(line.Params{}))
	b.AddSource(register.New())
	b.AddSource(pathhistory.New())
	b.AddSource(junkfile.New())
	b.AddSource(rg.New(
		rg.Params{
			Args: []string{
				"--hidden",
				"--glob=!.git",
				"--smart-case",
				"--json",
			},
			Category: true,
			Highlights: rg.Highlights{
				Path:   "Directory",
				LineNr: "LineNr",
				Word:   "Search",
			},
		}))
	b.AddSource(fileexternal.New(fileexternal.Params{}))
	b.AddSourceAs("filegit", fileexternal.New(
		fileexternal.Params{
			Cmd: []string{
				"git",
				"ls-files",
				"-co",
				"--exclude-standard",
			},
		},
	))
	b.AddSourceAs("filerg", fileexternal.New(
		fileexternal.Params{
			Cmd: []string{
				"rg",
				"--files",
				"--glob",
				"!.git",
				"--color",
				"never",
				"--no-messages",
			},
			UpdateItems: 50000,
		}))
	b.AddSource(termtab.NewSource())
	b.AddSource(shellhistory.New(shellhistory.Params{
		Paths: []string{"~/.cache/goda-term-shell-history"},
	}))

	b.AddFilter(matchersubstring.New(
		matchersubstring.Params{
			HighlightMatched: "PmenuMatch",
		},
	))
	b.AddFilter(matcherhidden.New())
	b.AddFilter(matcherrelative.New())
	b.AddFilter(matcherfiles.New(matcherfiles.Params{}))
	b.AddFilter(sorteralpha.New())
	b.AddFilter(sortermtime.New())
	b.AddFilter(converterhldir.New(
		converterhldir.Params{
			HlGroup: converterhldir.Groups{
				"Directory",
				"Keyword",
			},
		}))

	b.AddKind(kindfile.New())
	b.AddKind(url.New())
	b.AddKind(word.New())
	b.AddKind(termtab.NewKind())

	b.AddColumn(filename.New(filename.DefaultParams()))

	// setAlias("_", "action", "tabopen", "open")
	b.AddActionAlias("tabopen", "open")

	b.PatchGlobal(fi.Options{
		UI: "ff",
		UIOptions: map[string]fi.UIOptions{
			"_": {
				FilterInputFunc:     "cmdline#input",
				FilterInputOptsFunc: "cmdline#input_opts",
			},
		},
		UIParams: map[string]fi.Params{
			"ff": {
				"autoAction": map[string]any{
					"name": "preview",
				},
				"floatingBlend":  20,
				"floatingBorder": "none",
				"highlights": map[string]any{
					"floating":       "Normal",
					"floatingBorder": "Special",
				},
				"maxHighlightItems":     50,
				"onPreview":             "GodaFiOnPreview",
				"previewFloating":       true,
				"previewFloatingBorder": "single",
				"winWidth":              100,
			},
		},
		SourceOptions: map[string]fi.SourceOptions{
			"_": {
				Matchers: []string{
					"matchersubstring",
				},
				IgnoreCase: new(true),
				SmartCase:  new(true),
			},
			"app": {
				DefaultAction: "executeSystem",
			},
			"fileold": {
				Matchers: []string{
					"matcherrelative",
					"matchersubstring",
				},
				Converters: []string{"converterhldir"},
			},
			"filegit": {
				Matchers: []string{
					"matcherrelative",
					"matchersubstring",
				},
				Sorters:    []string{"sortermtime"},
				Converters: []string{"converterhldir"},
			},
			"filerec": {
				Matchers: []string{
					"matchersubstring",
					"matcherhidden",
				},
				Sorters:    []string{"sortermtime"},
				Converters: []string{"converterhldir"},
			},
			"file": {
				Matchers: []string{
					"matchersubstring",
					"matcherhidden",
				},
				Sorters:    []string{"sorteralpha"},
				Converters: []string{"converterhldir"},
			},
			"rg": {
				Matchers: []string{
					"matchersubstring",
					"matcherfiles",
				},
			},
			"term_shell_history": {
				DefaultAction: "execute",
			},
		},
		KindOptions: map[string]fi.KindOptions{
			"file":     {DefaultAction: "open"},
			"url":      {DefaultAction: "browse"},
			"word":     {DefaultAction: "append"},
			"term_tab": {DefaultAction: "switch"},
		},
		ActionOptions: map[string]fi.ActionOptions{
			"tabopen":      {Quit: new(false)},
			"narrow":       {Quit: new(false)},
			"copy":         {Quit: new(false)},
			"move":         {Quit: new(false)},
			"link":         {Quit: new(false)},
			"paste":        {Quit: new(false)},
			"delete":       {Quit: new(false)},
			"trash":        {Quit: new(false)},
			"rename":       {Quit: new(false)},
			"newFile":      {Quit: new(false)},
			"newDirectory": {Quit: new(false)},
			"undo":         {Quit: new(false)},
		},

		SourceParams: map[string]fi.Params{
			"register": {
				"clipboardHistory": 100,
			},
		},
		ActionParams: map[string]fi.Params{
			"tabopen": {
				"command": "tabedit",
			},
		},
	})

	b.Main()
}
