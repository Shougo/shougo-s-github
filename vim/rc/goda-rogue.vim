" goda-rogue {{{
for [key, dir] in items(#{
      \   h: 'left',
      \   j: 'down',
      \   k: 'up',
      \   l: 'right',
      \   y: 'upleft',
      \   u: 'upright',
      \   b: 'downleft',
      \   n: 'downright',
      \ })

  execute $'nnoremap <buffer><nowait> {key} <Cmd>call goda_rogue#do("move", "{dir}")<CR>'
  execute $'nnoremap <buffer><nowait> {key->toupper()} <Cmd>call goda_rogue#do("dash", "{dir}")<CR>'
  execute $'nnoremap <buffer><nowait> g{key} <Cmd>call goda_rogue#do("turn", "{dir}")<CR>'
  execute $'nnoremap <buffer><nowait> z{key} <Cmd>call goda_rogue#do("rush", "{dir}")<CR>'
endfor

nnoremap <buffer><nowait> <Space> <Cmd>call goda_rogue#do('attack')<CR>
nnoremap <buffer><nowait> t <Cmd>call goda_rogue#do('turn')<CR>
nnoremap <buffer><nowait> . <Cmd>call goda_rogue#do('wait')<CR>
nnoremap <buffer><nowait> > <Cmd>call goda_rogue#do('stairs')<CR>
nnoremap <buffer><nowait> i <Cmd>call goda_rogue#do('inventory')<CR>
nnoremap <buffer> ;; <Cmd>call goda_rogue#do('foot')<CR>
nnoremap <buffer><nowait> , <Cmd>call goda_rogue#do('pickup')<CR>
nnoremap <buffer><nowait> f <Cmd>call goda_rogue#do('shoot')<CR>
nnoremap <buffer><nowait> x <Cmd>call goda_rogue#do('look')<CR>
nnoremap <buffer><nowait> c <Cmd>call goda_rogue#do('catalog')<CR>
nnoremap <buffer><nowait> e <Cmd>call goda_rogue#do('monsters')<CR>
nnoremap <buffer><nowait> o <Cmd>call goda_rogue#do('order')<CR>
nnoremap <buffer><nowait> w <Cmd>call goda_rogue#memo()<CR>
nnoremap <buffer><nowait> W <Cmd>call goda_rogue#memo('all')<CR>
nnoremap <buffer><nowait> m <Cmd>call goda_rogue#do('map')<CR>
nnoremap <buffer><nowait> I <Cmd>call goda_rogue#do('items')<CR>
nnoremap <buffer><nowait> v <Cmd>call goda_rogue#do('messages')<CR>
nnoremap <buffer><nowait> M <Cmd>call goda_rogue#do('log')<CR>
nnoremap <buffer><nowait> S <Cmd>call goda_rogue#suspend()<CR>
nnoremap <buffer><nowait> q <Cmd>call goda_rogue#suspend()<CR>

nnoremap <buffer><nowait> d <Cmd>call goda_rogue#do('debug')<CR>

" A bot plays the run on; again (or any key), the player again.
nnoremap <buffer><nowait> a <Cmd>call goda_rogue#bot_play()<CR>
" Watching a replay or a bot: pause, step, ten steps, to the end.
nnoremap <buffer><nowait> p <Cmd>call goda_rogue#replay_pause()<CR>
nnoremap <buffer><nowait> ] <Cmd>call goda_rogue#replay_step()<CR>
nnoremap <buffer><nowait> } <Cmd>call goda_rogue#replay_step(10)<CR>
nnoremap <buffer><nowait> G <Cmd>call goda_rogue#replay_step(-1)<CR>
nnoremap <buffer><nowait> + <Cmd>call goda_rogue#replay_speed('*2')<CR>
nnoremap <buffer><nowait> - <Cmd>call goda_rogue#replay_speed('/2')<CR>
"}}}
