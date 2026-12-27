" branchmanager.vim - the name of the current Git branch
" It shows in the status line of vim-status-quo, or in yours.
" Requires: Vim 8.0 or later.
" License:  MIT (see LICENSE)

if exists('g:loaded_branchmanager') || &compatible || v:version < 800
  finish
endif
let g:loaded_branchmanager = 1

let s:save_cpo = &cpo
set cpo&vim

command! -bar BranchManager call branchmanager#show()
nnoremap <silent> <Plug>(branchmanager) :<C-u>call branchmanager#show()<CR>

" The branch may change outside of Vim: look again when Vim gets the focus,
" after a command of the shell, and when no key was pressed for a while.
augroup branchmanager
  autocmd!
  autocmd BufEnter,BufFilePost,BufWritePost,FocusGained,ShellCmdPost,CursorHold,CursorHoldI *
        \ call branchmanager#check()
augroup END

" The part "branch" of vim-status-quo. vim-status-quo is not needed: this only
" fills a dictionary.
if !exists('g:statusquo_parts')
  let g:statusquo_parts = {}
endif
let g:statusquo_parts['branch'] = {'text': 'branchmanager#statusline', 'side': 'left',
      \ 'priority': 70, 'inactive': 1}

" Options shown in vim-tuner (:Tuner). vim-tuner is not needed either.
if !exists('g:tuner_registry')
  let g:tuner_registry = {}
endif
let g:tuner_registry['vim-branch-manager'] = {
      \ 'description': 'Name of the current Git branch, for the status line (:BranchManager).',
      \ 'description_fr': 'Nom de la branche Git courante, pour la barre d''etat (:BranchManager).',
      \ 'options': [
      \   {'name': 'branchmanager_prefix', 'type': 'string', 'default': '',
      \    'on_change': 'branchmanager#redraw',
      \    'description': 'Text before the name of the branch, for example "git:".',
      \    'description_fr': 'Texte devant le nom de la branche, par exemple "git:".'},
      \   {'name': 'branchmanager_length', 'type': 'number', 'default': 30,
      \    'on_change': 'branchmanager#redraw',
      \    'description': 'Longest name, in characters; a longer one is cut. 0: no limit.',
      \    'description_fr': 'Nom le plus long, en caracteres ; un nom plus long est coupe. 0 : pas de limite.'},
      \   {'name': 'branchmanager_state', 'type': 'bool', 'default': 1,
      \    'on_change': 'branchmanager#redraw',
      \    'description': 'Show what is in progress: main|MERGE, REBASE, BISECT...',
      \    'description_fr': 'Montrer ce qui est en cours : main|MERGE, REBASE, BISECT...'},
      \ ]}

let &cpo = s:save_cpo
unlet s:save_cpo
