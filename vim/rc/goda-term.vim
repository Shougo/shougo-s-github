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
" with the theme of prompt.zsh: " main↓1↑2|X1O2+3…4", " main|✓", " :1a2b3c4|✓"
" (detached); then the files changed, as "git status --short" ("|  M
" path"), and a line of each unsaved buffer of the repository.
" As git-prompt.zsh, asynchronous: what is known at once (nothing the first
" time in a repository), and the prompt drawn again when git status ends
" (goda_term#ui#shell#redraw_user_prompt()). git status runs for each
" prompt: what a command did is not in the files of {gitdir} (git apply,
" an edit), nor is when (a command of less than 2s after the last status).
" With {sync}, it waits for git (and runs once in 2s at most).
function! GodaShellGitStatus(sync = v:false) abort
  const gitdir = '.git'->finddir(';')
  if gitdir ==# ''
    return ''
  endif

  if !'s:cached_status'->exists()
    let s:cached_status = {}
  endif

  const full_gitdir = gitdir->fnamemodify(':p')
  const root = full_gitdir->fnamemodify(':h:h')
  const gitdir_time = full_gitdir->getftime()
  const cache = s:cached_status->get(full_gitdir, {})
  if !a:sync
    " Not for the prompt drawn again when git status ends: it would run
    " again, and again.
    if !s:->get('git_redrawing', v:false)
      call GodaShellGitStart(full_gitdir, root, gitdir_time)
    endif
  elseif cache->empty()
        \ || gitdir_time > cache.timestamp
        \ || localtime() > cache.check + 1
    let lines = systemlist(
          \ 'git --no-optional-locks status --branch --porcelain=v2')
    call GodaShellGitDone(#{ gitdir: full_gitdir, time: gitdir_time,
          \ out: v:shell_error ? [] : lines }, v:shell_error, v:false)
  endif

  let status = s:cached_status->get(full_gitdir, #{ status: '' }).status

  " Detect unsaved buffers
  for buf in #{ buflisted: 1 }->getbufinfo()
    if buf.changed && buf.name !=# '' && buf.name->stridx(root .. '/') == 0
      let status .= "\n"
      let status .= printf('|    %s (unsaved)', buf.name->fnamemodify(':.'))
    endif
  endfor

  return status
endfunction

" git status of the repository {gitdir} in a job, once at a time: asked
" while one runs, it runs again when that one ends (which may have read the
" files before the last command changed them).
" --no-optional-locks: as git-prompt.zsh (GIT_OPTIONAL_LOCKS=0), not to
" lock the index of the git of the user (nor to change {gitdir}).
" (In the current directory: the paths of the files are relative to it.)
function! GodaShellGitStart(gitdir, root, time) abort
  if !'s:git_jobs'->exists()
    let s:git_jobs = {}
  endif
  if s:git_jobs->has_key(a:gitdir)
    let s:git_jobs[a:gitdir].again = [a:root, a:time, getcwd()]
    return
  endif
  call GodaShellGitRun(a:gitdir, a:time, getcwd())
endfunction

function! GodaShellGitRun(gitdir, time, cwd) abort
  let state = #{ gitdir: a:gitdir, time: a:time, out: [] }
  let s:git_jobs[a:gitdir] = #{ again: [] }
  let s:git_jobs[a:gitdir].job =
        \ { has('nvim') ? 'job#nvim#' : 'job#vim#' }start(
        \ [
        \   'git',
        \   '--no-optional-locks',
        \   'status',
        \   '--branch',
        \   '--porcelain=v2',
        \ ], #{
        \   cwd: a:cwd,
        \   on_stdout: { data -> GodaShellGitOut(state, data) },
        \   on_exit: { code -> GodaShellGitDone(state, code, v:true) },
        \ })
endfunction

" The output of the job: {data} as the lines of a channel (the first goes
" on with the last of before).
function! GodaShellGitOut(state, data) abort
  if a:state.out->empty()
    let a:state.out = a:data->copy()
  else
    let a:state.out[-1] ..= a:data[0]
    let a:state.out += a:data[1:]
  endif
endfunction

function! GodaShellGitDone(state, code, redraw) abort
  let again = []
  if 's:git_jobs'->exists() && s:git_jobs->has_key(a:state.gitdir)
    let again = s:git_jobs[a:state.gitdir].again
    call remove(s:git_jobs, a:state.gitdir)
  endif
  let s:cached_status[a:state.gitdir] = #{
        \   check: localtime(),
        \   timestamp: a:state.time,
        \   status: a:code == 0
        \     ? ([a:state.out->filter({ _, l -> l !=# '' })
        \         ->GodaShellGitPrompt()]
        \        + a:state.out->GodaShellGitFiles())->join("\n")
        \     : '',
        \ }
  " (Its autoload file is loaded: the prompt was drawn.)
  if a:redraw && '*goda_term#ui#shell#redraw_user_prompt'->exists()
    let s:git_redrawing = v:true
    try
      call goda_term#ui#shell#redraw_user_prompt()
    finally
      let s:git_redrawing = v:false
    endtry
  endif
  if !again->empty()
    call GodaShellGitRun(a:state.gitdir, again[1], again[2])
  endif
endfunction

" The files of the lines of "git status --porcelain=v2", as those of "git
" status --short": "|  M path", "| R  old -> new", "| ?? path".
function! GodaShellGitFiles(lines) abort
  let files = []
  for line in a:lines
    let type = line[0]
    if type ==# '1'
      " 1 XY sub mH mI mW hH hI path
      let [xy, path] = [line[2 : 3], line->matchstr('^\%(\S\+ \)\{8}\zs.*')]
    elseif type ==# '2'
      " 2 XY sub mH mI mW hH hI Xscore path<Tab>origPath
      let paths = line->matchstr('^\%(\S\+ \)\{9}\zs.*')->split('\t', 1)
      let [xy, path] = [line[2 : 3], paths->get(1, '') .. ' -> ' .. paths[0]]
    elseif type ==# 'u'
      " u XY sub m1 m2 m3 mW h1 h2 h3 path
      let [xy, path] = [line[2 : 3], line->matchstr('^\%(\S\+ \)\{10}\zs.*')]
    elseif type ==# '?'
      let [xy, path] = ['??', line[2 :]]
    else
      continue
    endif
    call add(files, '| ' .. xy->tr('.', ' ') .. ' ' .. path)
  endfor
  return files
endfunction

" The prompt of the lines of "git status --branch --porcelain=v2", as the
" awk of git-prompt.zsh.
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
  for [symbol, n] in [['X', unmerged], ['O', staged], ['+', unstaged],
        \ ['…', untracked]]
    let prompt ..= n > 0 ? symbol .. n : ''
  endfor
  if unmerged + staged + unstaged + untracked == 0
    let prompt ..= '✓'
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

" Back from another application: the prompts of the shell buffers shown,
" as things are now (as on BufEnter in a shell buffer).
augroup goda-term-ui-shell-focus
  autocmd!
  autocmd FocusGained * call GodaShellRedrawPrompts()
augroup END
function! GodaShellRedrawPrompts() abort
  " (Not to load the autoload file of the UI before a shell buffer.)
  if '*goda_term#ui#shell#redraw_user_prompt'->exists()
    call goda_term#ui#shell#redraw_user_prompt()
  endif
endfunction

" :cd in a terminal or a shell buffer: the shell goes there too.
function! GodaTermDirChanged() abort
  if v:event->has_key('cwd')
        \ && t:->get('goda_term_ui_last_directory') !=# v:event.cwd
    call goda_term#ui#do_action('cd', #{ directory: v:event.cwd })
  endif
endfunction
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
  " Of this buffer only: "autocmd!" would remove those of the other
  " terminal buffers.
  autocmd! * <buffer>
  autocmd DirChanged <buffer> call GodaTermDirChanged()
augroup END

tnoremap <buffer><expr> <Esc>
      \ goda_term#ui#terminal#command_line#escape()
for key in ['i', 'a', 'I', 'A']
  execute 'nnoremap <buffer>' key
        \ '<Cmd>call goda_term#ui#terminal#command_line#insert('
        \ .. string(key) .. ')<CR>'
endfor
for key in ['c', 'd', 'x', 'X', 's', 'S', 'C', 'D', 'r', 'p', 'P', '~']
  execute 'nnoremap <buffer>' key
        \ '<Cmd>call goda_term#ui#terminal#command_line#edit('
        \ .. string(key) .. ')<CR>'
endfor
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
      let status = GodaShellGitStatus(v:true)->split("\n")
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
  " Of this buffer only: "autocmd!" would remove those of the other shell
  " buffers.
  autocmd! * <buffer>
  autocmd DirChanged <buffer> call GodaTermDirChanged()
augroup END
" }}}
