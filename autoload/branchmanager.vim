" autoload/branchmanager.vim - find the branch of a file
"
" No program is run: the branch is read in the files of the .git folder. What
" is found is kept, so that the status line never reads the disk, and read
" again by branchmanager#check(). The only exception is the "reftable" format
" of recent Git versions, where the git command is asked when a branch moved.

let s:save_cpo = &cpo
set cpo&vim

" {folder: path of its .git folder, '' when it is not in a repository}
let s:folders = {}
" {.git folder: {'name', 'state', 'detached', 'root', 'gitdir'}}
let s:repositories = {}
let s:tables = {}
let s:none = {'name': '', 'state': '', 'detached': 0, 'root': '', 'gitdir': ''}

function! s:opt(name, default) abort
  let value = get(g:, 'branchmanager_' . a:name, a:default)
  return type(value) == type(a:default) ? value : a:default
endfunction

" ------------------------------------------------------------------- files

" The first line of a file, '' if it cannot be read.
function! s:first_line(path) abort
  if !filereadable(a:path)
    return ''
  endif
  try
    return substitute(get(readfile(a:path, '', 1), 0, ''), '\r$', '', '')
  catch
    return ''
  endtry
endfunction

" [.git folder, root of the files] for {folder}, ['', ''] outside of a
" repository. .git is a file in a worktree and in a submodule.
function! s:locate(folder) abort
  let folder = a:folder
  while 1
    let git = substitute(folder, '[/\\]$', '', '') . '/.git'
    if isdirectory(git) && filereadable(git . '/HEAD')
      return [git, folder]
    elseif filereadable(git)
      let target = matchstr(s:first_line(git), '^gitdir: \zs.*')
      if target !=# ''
        if target !~# '^\%(/\|\a:[/\\]\)'
          let target = substitute(folder, '[/\\]$', '', '') . '/' . target
        endif
        let target = simplify(target)
        if filereadable(target . '/HEAD')
          return [target, folder]
        endif
      endif
    endif
    let parent = fnamemodify(folder, ':h')
    if parent ==# folder || parent ==# '.' || parent ==# ''
      return ['', '']
    endif
    let folder = parent
  endwhile
endfunction

function! s:branch(ref) abort
  return substitute(a:ref, '^refs/\%(heads/\)\?', '', '')
endfunction

" In a repository of the "reftable" format, HEAD tells nothing. The list of
" the tables changes each time a branch does: ask git only then.
function! s:ask(git, root) abort
  let list = a:git . '/reftable/tables.list'
  let key = filereadable(list) ? join(readfile(list), "\n") : ''
  if get(get(s:tables, a:git, {}), 'key', "\n") !=# key
    let name = ''
    let detached = 0
    if executable('git')
      let git = 'git -C ' . shellescape(a:root) . ' '
      let quiet = has('win32') ? ' 2>NUL' : ' 2>/dev/null'
      let name = substitute(system(git . 'symbolic-ref HEAD' . quiet), '\n.*', '', '')
      if v:shell_error || name ==# ''
        let name = strpart(system(git . 'rev-parse HEAD' . quiet), 0, 7)
        let detached = 1
        if v:shell_error
          let name = ''
        endif
      endif
    endif
    let s:tables[a:git] = {'key': key, 'name': s:branch(name), 'detached': detached}
  endif
  return s:tables[a:git]
endfunction

" Read the state of the repository.
function! s:read(git, root) abort
  let info = {'name': '', 'state': '', 'detached': 0, 'root': a:root, 'gitdir': a:git}
  let head = s:first_line(a:git . '/HEAD')
  if head ==# 'ref: refs/heads/.invalid'
    let answer = s:ask(a:git, a:root)
    let info.name = answer.name
    let info.detached = answer.detached
  elseif head =~# '^ref: '
    let info.name = s:branch(substitute(head, '^ref:\s*', '', ''))
  elseif head =~# '^\x\{40,}$'
    let info.name = strpart(head, 0, 7)
    let info.detached = 1
  endif

  for folder in ['rebase-merge', 'rebase-apply']
    if isdirectory(a:git . '/' . folder)
      let info.state = filereadable(a:git . '/' . folder . '/applying') ? 'AM' : 'REBASE'
      " HEAD is detached during a rebase: show the branch being moved.
      let name = s:first_line(a:git . '/' . folder . '/head-name')
      if name =~# '^refs/'
        let info.name = s:branch(name)
        let info.detached = 0
      endif
      return info
    endif
  endfor
  for [file, state] in [['MERGE_HEAD', 'MERGE'], ['CHERRY_PICK_HEAD', 'PICK'],
        \ ['REVERT_HEAD', 'REVERT'], ['BISECT_LOG', 'BISECT']]
    if filereadable(a:git . '/' . file)
      let info.state = state
      break
    endif
  endfor
  return info
endfunction

" ----------------------------------------------------------------- lookup

" The folder of a buffer, '' for those that are not files.
function! s:folder(buffer) abort
  let nr = bufnr(a:buffer)
  let name = bufname(nr)
  if nr < 0 || getbufvar(nr, '&buftype') !=# '' || name =~# '^\a[a-z0-9+.-]\+:[/\\]\{2}'
    return ''
  endif
  return name ==# '' ? getcwd() : fnamemodify(name, ':p:h')
endfunction

function! s:info(folder, again) abort
  if a:folder ==# ''
    return s:none
  endif
  if a:again || !has_key(s:folders, a:folder)
    if len(s:folders) > 1000
      let s:folders = {}
    endif
    let [git, root] = s:locate(a:folder)
    let s:folders[a:folder] = git
    if git !=# ''
      let s:repositories[git] = s:read(git, root)
    endif
  endif
  let git = s:folders[a:folder]
  return git ==# '' ? s:none : s:repositories[git]
endfunction

" Look at the repositories of the windows of the tab page again. When
" something changed, the status lines are drawn and an event is triggered.
function! branchmanager#check() abort
  let changed = 0
  let seen = {}
  for nr in tabpagebuflist()
    let folder = s:folder(nr)
    if folder !=# '' && !has_key(seen, folder)
      let seen[folder] = 1
      let old = has_key(s:folders, folder) ? copy(s:info(folder, 0)) : {}
      if s:info(folder, 1) != old
        let changed = 1
      endif
    endif
  endfor
  if changed
    call branchmanager#redraw()
    if exists('#User#BranchManagerChanged')
      doautocmd <nomodeline> User BranchManagerChanged
    endif
  endif
endfunction

function! branchmanager#redraw(...) abort
  redrawstatus!
endfunction

" --------------------------------------------------------------- functions

" {'name', 'state', 'detached', 'root', 'gitdir'} for a buffer.
function! branchmanager#info(...) abort
  return copy(s:info(s:folder(a:0 ? a:1 : '%'), 0))
endfunction

" The name of the branch of a buffer, '' outside of a repository.
function! branchmanager#name(...) abort
  return s:info(s:folder(a:0 ? a:1 : '%'), 0).name
endfunction

" What the status line shows: main, (1a2b3c4), main|MERGE
function! branchmanager#statusline() abort
  let info = s:info(s:folder('%'), 0)
  if info.name ==# ''
    return ''
  endif
  let name = info.name
  let limit = s:opt('length', 30)
  if limit > 0 && strchars(name) > limit
    let name = strcharpart(name, 0, max([limit - 2, 1])) . '..'
  endif
  if info.detached
    let name = '(' . name . ')'
  endif
  return s:opt('prefix', '') . name
        \ . (info.state !=# '' && s:opt('state', 1) ? '|' . info.state : '')
endfunction

" :BranchManager
function! branchmanager#show() abort
  call branchmanager#check()
  let info = branchmanager#info('%')
  if info.name ==# ''
    echo 'BranchManager: not in a Git repository'
    return
  endif
  let name = info.detached ? 'commit ' . info.name . ' (no branch)' : info.name
  let state = info.state ==# '' ? '' : '  ' . info.state . ' in progress'
  echohl Title
  echo name
  echohl WarningMsg
  echon state
  echohl None
  " On one line, or Vim asks to press Enter: the end of the path matters more.
  let room = &columns - strdisplaywidth(name . state) - 3 - (&showcmd ? 11 : 0) - (&ruler ? 19 : 0)
  let root = strtrans(fnamemodify(info.root, ':~'))
  if strdisplaywidth(root) > room
    while root !=# '' && strdisplaywidth(root) > room - 2
      let root = substitute(root, '^.', '', '')
    endwhile
    let root = root ==# '' ? '' : '..' . root
  endif
  echon root ==# '' ? '' : '  ' . root
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
