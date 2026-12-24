" Bash
let g:is_bash = v:true

" Ruby
let g:ruby_no_expensive = v:true

" Python
let g:python_indent = {}
let g:python_indent.open_paren = 'shiftwidth()'
let g:python_indent.nested_paren = 'shiftwidth()'
let g:python_indent.continue = 'shiftwidth()'
let g:python_indent.closed_paren_align_last_line = v:false

" Java
let g:java_highlight_functions = 'style'
let g:java_highlight_all = v:true
let g:java_highlight_debug = v:true
let g:java_allow_cpp_keywords = v:true
let g:java_space_errors = v:true

" Tex
let g:tex_flavor = 'latex'

" markdown
let g:vim_markdown_frontmatter = v:true
let g:vim_markdown_toml_frontmatter = v:true
let g:vim_markdown_json_frontmatter = v:true
let g:vim_markdown_no_default_key_mappings = v:true

" help
let g:help_example_languages = #{
      \   go: 'go',
      \   lua: 'lua',
      \   sh: 'sh',
      \   toml: 'toml',
      \   typescript: 'typescript',
      \   vim: 'vim',
      \ }

" typst
let g:typst_embedded_languages = [
      \   'c',
      \   'cpp',
      \   'java',
      \   'python',
      \   'vim',
      \ ]

" Enable modeline for only Vim help files.
autocmd MyAutoCmd BufRead,BufWritePost *.txt,*.jax
      \ if &l:filetype ==# 'help'
      \ | setlocal modeline
      \ | endif
autocmd MyAutoCmd BufRead,BufNewFile *.jax setlocal filetype=help

" Disable quotes keyword.
autocmd MyAutoCmd BufEnter,BufRead,BufNewFile *.md setlocal iskeyword-='

" For auto completion in gitcommit buffer.
autocmd MyAutoCmd BufReadPost COMMIT_EDITMSG call vimrc#append_diff()

" Xonsh filetype
autocmd MyAutoCmd BufRead,BufNewFile *.xonsh setlocal filetype=python

" Update filetype.
autocmd MyAutoCmd BufWritePost * nested
      \ : if &l:filetype ==# '' || 'b:ftdetect'->exists()
      \ |   unlet! b:ftdetect
      \ |   silent filetype detect
      \ | endif

" from https://github.com/kuuote/dotvim/blob/46760385/conf/rc/autocmd.vim#L5
function! s:chmod(file) abort
  const perm = a:file->getfperm()
  if perm ==# ''
    return
  endif

  " Add only the owner's "x" and keep the other bits as they are.
  const newperm = perm[0:1] .. 'x' .. perm[3:]
  if perm !=# newperm
    call setfperm(a:file, newperm)
  endif
endfunction
autocmd MyAutoCmd BufWritePost * nested
      \ : if &l:buftype ==# ''
      \   && expand('<afile>') !=# ''
      \   && getline(1)->stridx('#!/') ==# 0
      \ | call s:chmod(expand('<afile>'))
      \ | endif

" Make directory automatically.
autocmd MyAutoCmd BufWritePre * nested
      \ call s:mkdir_as_necessary('<afile>:p:h'->expand(), v:cmdbang)
function! s:mkdir_as_necessary(dir, force) abort
  if a:dir->isdirectory() || &l:buftype !=# ''
    return
  endif

  const message = printf('"%s" does not exist. Create? [y/N] ', a:dir)
  if a:force || message->input() =~? '^y\%[es]$'
    call mkdir(a:dir->iconv(&encoding, &termencoding), 'p')
  endif
endfunction

" Remove saved empty file automatically.
autocmd MyAutoCmd BufWritePost * nested
      \ call s:remove_empty_file('<afile>:p'->expand())
function! s:remove_empty_file(file) abort
  if !a:file->filereadable()
        \ || &l:buftype !=# ''
        \ || a:file->readfile('', 1)->len() > 0
    return
  endif

  const message = printf('"%s" is empty. Remove? [y/N] ', a:file)
  if message->input() !~? '^y\%[es]$'
    return
  endif

  const bufnr = bufnr(a:file)
  if a:file->delete() ==# 0
    enew
    if bufnr > 0 && bufnr->bufexists()
      execute 'bdelete!' bufnr
    endif
  endif
endfunction

" Disable syntax for huge files
autocmd MyAutoCmd BufReadPre *
      \ : if '<afile>'->expand()->getfsize() > 1000000
      \ |   setlocal eventignorewin=FileType
      \ | endif

" For zsh "edit-command-line".
autocmd MyAutoCmd BufRead /tmp/* setlocal wrap

" Disable default plugins.
let g:loaded_2html_plugin      = v:true
let g:loaded_getscriptPlugin   = v:true
let g:loaded_gtags             = v:true
let g:loaded_gtags_cscope      = v:true
let g:loaded_gzip              = v:true
let g:loaded_logiPat           = v:true
let g:loaded_man               = v:true
let g:loaded_matchit           = v:true
let g:loaded_matchparen        = v:true
let g:loaded_netrwFileHandlers = v:true
let g:loaded_netrwPlugin       = v:true
let g:loaded_netrwSettings     = v:true
let g:loaded_shada_plugin      = v:true
let g:loaded_spellfile_plugin  = v:true
let g:loaded_tarPlugin         = v:true
let g:loaded_tutor_mode_plugin = v:true
let g:loaded_vimballPlugin     = v:true
let g:loaded_zipPlugin         = v:true
