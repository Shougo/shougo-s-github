" hook_add {{{
let g:goda_term#config_dir = '$BASE_DIR/goda-term'->expand()

nnoremap [Space]s  <Cmd>call goda_term#start(#{
      \   name: t:->get('goda_term_ui_shell_last_name',
      \                 'shell-' .. win_getid()),
      \   ui: 'shell',
      \ })<CR>
nnoremap [Space]t <Cmd>call goda_term#start(#{
      \   name: t:->get('goda_term_ui_terminal_last_name',
      \                 'terminal-' .. win_getid()),
      \   ui: 'terminal',
      \ })<CR>

nnoremap <C-t> <Cmd>call goda_fi#start(#{
      \   name: 'term',
      \   sync: v:true,
      \   sources: ['term_tab'],
      \   uiParams: #{ ff: #{
      \     split: has('nvim') ? 'floating' : 'horizontal',
      \     winRow: 1,
      \     autoResize: v:true,
      \     cursorPos: tabpagenr(),
      \   } },
      \ })<CR>

nnoremap sD  <Cmd>call goda_term#ui#kill_editor()<CR>
" }}}

" hook_source {{{
" The git status of the prompt, as git-prompt.zsh (woefe/git-prompt.zsh)
" with the theme of prompt.zsh: " main↓1↑2|X1O2+3…4", " main|✔", " :1a2b3c4|✔"
" (detached). Then a line of each unsaved buffer of the repository.
function! GodaShellGitStatus() abort
  const gitdir = '.git'->finddir(';')
  if gitdir ==# ''
    return ''
  endif

  if !'s:cached_status'->exists()
    let s:cached_status = {}
  endif

  const full_gitdir = gitdir->fnamemodify(':p')
  const gitdir_time = full_gitdir->getftime()
  const now = localtime()
  if !s:cached_status->has_key(full_gitdir)
        \ || gitdir_time > s:cached_status[full_gitdir].timestamp
        \ || now > s:cached_status[full_gitdir].check + 1
    " Synchronous: the first git status of a directory not seen for a while
    " can take seconds. --no-optional-locks: as git-prompt.zsh
    " (GIT_OPTIONAL_LOCKS=0), not to lock the index of the user's git.
    let lines = systemlist(
          \ 'git --no-optional-locks status --branch --porcelain=v2')
    let status = v:shell_error ? '' : GodaShellGitPrompt(lines)

    " Detect unsaved buffers
    const root = full_gitdir->fnamemodify(':h:h')
    for buf in #{ buflisted: 1 }->getbufinfo()
      if buf.changed && buf.name !=# '' && buf.name->stridx(root .. '/') == 0
        let status .= "\n"
        let status .= printf('|    %s (unsaved)', buf.name->fnamemodify(':.'))
      endif
    endfor

    let s:cached_status[full_gitdir] = #{
          \   check: now,
          \   timestamp: gitdir_time,
          \   status: status,
          \ }
  endif

  return s:cached_status[full_gitdir].status
endfunction

" The prompt of the lines of "git status --branch --porcelain=v2", as the awk
" of git-prompt.zsh.
function! GodaShellGitPrompt(lines) abort
  let oid = ''
  let head = ''
  let ahead = 0
  let behind = 0
  let [unmerged, staged, unstaged, untracked] = [0, 0, 0, 0]
  for line in a:lines
    let f = line->split(' ')
    if f->empty()
      continue
    elseif f[0] ==# '#' && f->len() >= 3
      if f[1] ==# 'branch.oid'
        let oid = f[2]
      elseif f[1] ==# 'branch.head'
        let head = f[2]
      elseif f[1] ==# 'branch.ab' && f->len() >= 4
        let ahead = f[2]->str2nr()
        let behind = -f[3]->str2nr()
      endif
    elseif f[0] ==# '?'
      let untracked += 1
    elseif f[0] ==# 'u'
      let unmerged += 1
    elseif (f[0] ==# '1' || f[0] ==# '2') && f->len() >= 2
      let staged += f[1][0] !=# '.'
      let unstaged += f[1][1] !=# '.'
    endif
  endfor

  " PREFIX, the branch (":" and the commit when detached), BEHIND, AHEAD,
  " SEPARATOR, UNMERGED, STAGED, UNSTAGED, UNTRACKED, or CLEAN.
  let prompt = ' ' .. (head ==# '(detached)' ? ':' .. oid[: 6] : head)
  let prompt ..= behind > 0 ? '↓' .. behind : ''
  let prompt ..= ahead > 0 ? '↑' .. ahead : ''
  let prompt ..= '|'
  for [symbol, n] in [
        \   ['X', unmerged],
        \   ['O', staged],
        \   ['+', unstaged],
        \   ['…', untracked],
        \ ]
    let prompt ..= n > 0 ? symbol .. n : ''
  endfor
  if unmerged + staged + unstaged + untracked == 0
    let prompt ..= '✔'
  endif
  return prompt
endfunction

" Set terminal colors
if has('nvim')
  let g:terminal_color_0  = '#6c6c6c'
  let g:terminal_color_1  = '#ff6666'
  let g:terminal_color_2  = '#66ff66'
  let g:terminal_color_3  = '#ffd30a'
  let g:terminal_color_4  = '#1e95fd'
  let g:terminal_color_5  = '#ff13ff'
  let g:terminal_color_6  = '#1bc8c8'
  let g:terminal_color_7  = '#c0c0c0'
  let g:terminal_color_8  = '#383838'
  let g:terminal_color_9  = '#ff4444'
  let g:terminal_color_10 = '#44ff44'
  let g:terminal_color_11 = '#ffb30a'
  let g:terminal_color_12 = '#6699ff'
  let g:terminal_color_13 = '#f820ff'
  let g:terminal_color_14 = '#4ae2e2'
  let g:terminal_color_15 = '#ffffff'
else
  let g:terminal_ansi_colors = [
        \ '#6c6c6c', '#ff6666', '#66ff66', '#ffd30a',
        \ '#1e95fd', '#ff13ff', '#1bc8c8', '#c0c0c0',
        \ '#383838', '#ff4444', '#44ff44', '#ffb30a',
        \ '#6699ff', '#f820ff', '#4ae2e2', '#ffffff',
        \ ]
endif

tnoremap <C-t> <Tab>
tnoremap <expr> <Tab>
      \ pum#visible()
      \ ? '<Cmd>call pum#map#select_relative(+1)<CR>'
      \ : '<Tab>'
tnoremap <expr> <S-Tab>
      \   pum#visible()
      \ ? '<Cmd>call pum#map#select_relative(-1)<CR>'
      \ : '<S-Tab>'
tnoremap <Down>   <Cmd>call pum#map#insert_relative(+1)<CR>
tnoremap <Up>     <Cmd>call pum#map#insert_relative(-1)<CR>
tnoremap <expr> <C-y>
      \   pum#visible()
      \ ? '<Cmd>call pum#map#confirm()<CR>'
      \ : ''
tnoremap <C-o>    <Cmd>call pum#map#confirm()<CR>
" }}}

" goda-term-terminal {{{
nnoremap <buffer> <C-n>
      \ <Cmd>call goda_term#ui#do_action('nextPrompt')<CR>
nnoremap <buffer> <C-p>
      \ <Cmd>call goda_term#ui#do_action('previousPrompt')<CR>
nnoremap <buffer> <C-y>
      \ <Cmd>call goda_term#ui#do_action('pastePrompt')<CR>
nnoremap <buffer> <CR>
      \ <Cmd>call goda_term#ui#do_action('executeLine')<CR>
nnoremap <buffer> [Space]gd
      \ <Cmd>call goda_term#ui#do_action('send', #{ str: 'git diff' })<CR>
nnoremap <buffer> [Space]gc
      \ <Cmd>call goda_term#ui#do_action('send', #{ str: 'git commit' })<CR>
nnoremap <buffer> [Space]gs
      \ <Cmd>call goda_term#ui#do_action('send', #{ str: 'git status' })<CR>
nnoremap <buffer> [Space]ga
      \ <Cmd>call goda_term#ui#do_action('setCommandLine', #{
      \   str: 'git add ',
      \ })<CR>A
nnoremap <buffer> [Space]gA
      \ <Cmd>call goda_term#ui#do_action('send', #{
      \   str: 'git commit --amend',
      \ })<CR>

" Send the text to the last terminal
xnoremap <CR>
      \ <Cmd>call goda_term#ui_action(
      \   t:goda_term_ui_terminal_last_name, 'send', #{
      \   str: getregion('v'->getpos(), '.'->getpos(),
      \                  #{ type: mode() })->join("\n"),
      \ })<CR>

augroup goda-term-ui-terminal
  autocmd!
  autocmd DirChanged <buffer>
        \ : if (v:event->has_key('cwd') &&
        \       t:->get('goda_term_ui_last_directory') !=# v:event.cwd)
        \ |   call goda_term#ui#do_action('cd', #{
        \       directory: v:event.cwd,
        \     })
        \ | endif
augroup END
" }}}

" goda-term-shell {{{
nnoremap <buffer> <C-n>
      \ <Cmd>call goda_term#ui#do_action('nextPrompt')<CR>
nnoremap <buffer> <C-p>
      \ <Cmd>call goda_term#ui#do_action('previousPrompt')<CR>
nnoremap <buffer> <C-y>
      \ <Cmd>call goda_term#ui#do_action('pastePrompt')<CR>
nnoremap <buffer> <CR>
      \ <Cmd>call goda_term#ui#do_action('executeLine')<CR>
inoremap <buffer> <CR>
      \ <Cmd>call goda_term#ui#do_action('executeLine')<CR>
inoremap <buffer> <C-c>
      \ <Cmd>call goda_term#ui#do_action('terminate')<CR>
inoremap <buffer> <C-z>
      \ <Cmd>call goda_term#ui#do_action('pushBufferStack')<CR>
nnoremap <buffer> [Space]gd
      \ <Cmd>call goda_term#ui#do_action('send', #{ str: 'git diff' })<CR>
nnoremap <buffer> [Space]gc
      \ <Cmd>call goda_term#ui#do_action('send', #{ str: 'git commit' })<CR>
nnoremap <buffer> [Space]gs <Cmd>call GodaShellGitStatusAll()<CR>
nnoremap <buffer> [Space]ga
      \ <Cmd>call goda_term#ui#do_action('setCommandLine', #{
      \   str: 'git add ',
      \ })<CR>A
nnoremap <buffer> [Space]gA
      \ <Cmd>call goda_term#ui#do_action('send', #{
      \   str: 'git commit --amend',
      \ })<CR>
nnoremap <buffer> [Space]gp
      \ <Cmd>call goda_term#ui#do_action('setCommandLine', #{
      \   str: 'git push',
      \ })<CR>
inoremap <buffer><expr> <C-n>
      \   pum#visible()
      \ ? '<Cmd>call pum#map#insert_relative(+1, "empty")<CR>'
      \ : goda_cmp#map#manual_complete(#{ sources: ['shellhistory'] })
inoremap <buffer><expr> <C-p>
      \   pum#visible()
      \ ? '<Cmd>call pum#map#insert_relative(-1, "empty")<CR>'
      \ : goda_cmp#map#manual_complete(#{ sources: ['shellhistory'] })

" git status in a repository; outside of one, the status of each repository
" under the current directory (only those with something to do).
function! GodaShellGitStatusAll() abort
  if '.git'->finddir(';') !=# ''
    call goda_term#ui#do_action('send', #{ str: 'git status' })
    return
  endif

  let lines = []
  for gitdir in '*/.git'->glob(v:true, v:true)->sort()
    let dir = gitdir->fnamemodify(':h')
    noautocmd let prev = chdir(dir)
    try
      let status = GodaShellGitStatus()->split("\n")
    finally
      noautocmd call chdir(prev)
    endtry
    " Changes, or commits not pushed / not pulled.
    if status->len() > 1 || status->get(0, '') =~# '[↑↓]'
      let lines += [dir .. status->get(0, '')] + status[1:]
    endif
  endfor
  if lines->empty()
    let lines = ['Nothing to commit, push or pull.']
  endif

  " The shell UI shows the output of a command: cat a file of the lines.
  const file = tempname()
  call writefile(lines, file)
  call goda_term#ui#do_action('send', #{
        \   str: 'cat ' .. file,
        \   noSaveHistory: v:true,
        \ })
endfunction

augroup goda-term-ui-shell
  autocmd!
  autocmd DirChanged <buffer>
        \ : if (v:event->has_key('cwd') &&
        \       t:->get('goda_term_ui_last_directory') !=# v:event.cwd)
        \ |   call goda_term#ui#do_action('cd', #{
        \       directory: v:event.cwd,
        \     })
        \ | endif
augroup END
" }}}
