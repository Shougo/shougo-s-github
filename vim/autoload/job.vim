" The output (stdout and stderr) of {command}: a List is run without a shell.
" NOTE: Not with job#vim#start()/job#nvim#start(): in Vim, a job may be dead
" before its output is read (it was cut), and more than 64KB of input fails
" (E630).
function! job#system(command, input='') abort
  let command = s:iconv(a:command, &encoding, 'char')
  if a:input->empty()
    let output = command->system()
  else
    let input = a:input->type() == v:t_list
          \ ? a:input->join("\n") .. "\n"
          \ : a:input
    let output = command->system(s:iconv(input, &encoding, 'char'))
  endif
  let s:status = v:shell_error
  return output->substitute('\r\n', '\n', 'g')
endfunction
" The exit status of the last job#system().
let s:status = 0
function! job#status() abort
  return s:status
endfunction

function! s:iconv(expr, from, to) abort
  if a:from ==# '' || a:to ==# '' || a:from ==? a:to
    return a:expr
  endif

  if a:expr->type() == v:t_list
    return a:expr->mapnew({ _, val -> iconv(val, a:from, a:to) })
  else
    let result = a:expr->iconv(a:from, a:to)
    return result !=# '' ? result : a:expr
  endif
endfunction
