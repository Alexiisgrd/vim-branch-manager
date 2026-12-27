" Run the tests from the root of the repository:
"
"   test/run.sh [path/to/vim]
"
" The exit code is 0 when every test passes. The git command is needed.

set nocompatible encoding=utf-8 hidden noswapfile
let s:root = expand('<sfile>:p:h:h')
execute 'set runtimepath^=' . fnameescape(s:root)
runtime plugin/branchmanager.vim

let s:results = []
" The settings of the user must not change the tests, nor the tests them.
let $GIT_CONFIG_GLOBAL = '/dev/null'
let $GIT_CONFIG_NOSYSTEM = '1'
for s:name in ['AUTHOR', 'COMMITTER']
  execute 'let $GIT_' . s:name . '_NAME = "test"'
  execute 'let $GIT_' . s:name . '_EMAIL = "test@example.com"'
endfor

function! s:git(dir, args) abort
  return system('cd ' . shellescape(a:dir) . ' && git ' . a:args . ' 2>&1')
endfunction

" A repository on the branch main, with one commit.
function! s:repository() abort
  let dir = resolve(tempname()) . ' a+b'
  call mkdir(dir . '/src/deep', 'p')
  call s:git(dir, 'init -q')
  call s:git(dir, 'symbolic-ref HEAD refs/heads/main')
  call writefile(['one'], dir . '/file.txt')
  call writefile(['one'], dir . '/src/deep/x.c')
  call s:git(dir, 'add . && git commit -q -m one')
  return dir
endfunction

function! s:edit(path) abort
  execute 'silent edit' fnameescape(a:path)
endfunction

function! s:line() abort
  call branchmanager#check()
  return branchmanager#statusline()
endfunction

function! Test_branch() abort
  let dir = s:repository()
  call s:edit(dir . '/src/deep/x.c')
  call assert_equal('main', branchmanager#statusline())
  call assert_equal({'name': 'main', 'state': '', 'detached': 0, 'root': dir, 'gitdir': dir . '/.git'},
        \ branchmanager#info())
  call s:git(dir, 'checkout -q -b feature/new-thing')
  " Nothing is read until an event.
  call assert_equal('main', branchmanager#name())
  doautocmd CursorHold
  call assert_equal('feature/new-thing', branchmanager#name())
  " A file and a folder that do not exist yet.
  call s:edit(dir . '/not/there/yet.txt')
  call assert_equal('feature/new-thing', s:line())
  " A branch without any commit.
  call s:git(dir, 'checkout -q --orphan empty')
  call assert_equal('empty', s:line())
  " Detached.
  call s:git(dir, 'checkout -q -f --detach main')
  let commit = s:git(dir, 'rev-parse HEAD')[0:6]
  call assert_equal('(' . commit . ')', s:line())
  call assert_equal(1, branchmanager#info().detached)
endfunction

function! Test_outside() abort
  let dir = resolve(tempname())
  call mkdir(dir)
  call s:edit(dir . '/a.txt')
  call assert_equal(['', ''], [s:line(), branchmanager#name()])
  call assert_match('not in a Git repository', execute('BranchManager'))
  " The repository is created later.
  call s:git(dir, 'init -q && git symbolic-ref HEAD refs/heads/later')
  call assert_equal('later', s:line())
  call assert_match('later  .*' . fnamemodify(dir, ':t'), execute('BranchManager'))
  " On one line, even in a narrow window.
  let columns = &columns
  for size in [20, 40, 60]
    let &columns = size
    let shown = substitute(execute('BranchManager'), '\n', '', 'g')
    call assert_true(shown =~# '^later' && strdisplaywidth(shown) < size, size . shown)
  endfor
  let &columns = columns
  " And removed.
  call delete(dir . '/.git', 'rf')
  call assert_equal('', s:line())
  " Broken files.
  call writefile(['gitdir: nowhere'], dir . '/.git')
  call assert_equal('', s:line())
  call delete(dir . '/.git')
  call mkdir(dir . '/.git')
  call writefile([], dir . '/.git/HEAD')
  call assert_equal('', s:line())
  call writefile(['garbage'], dir . '/.git/HEAD')
  call assert_equal('', s:line())
endfunction

function! Test_buffers() abort
  let dir = s:repository()
  let cwd = getcwd()
  execute 'cd' fnameescape(dir)
  enew
  call assert_equal('main', s:line())
  setlocal buftype=nofile
  call assert_equal('', s:line())
  execute 'cd' fnameescape(cwd)
  silent file http://example.com/x
  setlocal buftype=
  call assert_equal('', s:line())
  " Two windows, two repositories.
  let other = s:repository()
  call s:git(other, 'checkout -q -b second')
  call s:edit(dir . '/file.txt')
  let first = bufnr('%')
  execute 'silent split' fnameescape(other . '/file.txt')
  call branchmanager#check()
  call assert_equal(['main', 'second'], [branchmanager#name(first), branchmanager#name('%')])
  only
endfunction

function! Test_states() abort
  let dir = s:repository()
  call s:edit(dir . '/file.txt')
  call s:git(dir, 'checkout -q -b side')
  call writefile(['side'], dir . '/file.txt')
  call s:git(dir, 'commit -q -a -m side && git checkout -q main')
  call writefile(['main'], dir . '/file.txt')
  call s:git(dir, 'commit -q -a -m main')
  call s:git(dir, 'merge side')
  call assert_equal('main|MERGE', s:line())
  call assert_match('MERGE in progress', execute('BranchManager'))
  let g:branchmanager_state = 0
  call assert_equal('main', s:line())
  unlet g:branchmanager_state
  call s:git(dir, 'merge --abort')
  call assert_equal('main', s:line())
  call s:git(dir, 'cherry-pick side')
  call assert_equal('main|PICK', s:line())
  call s:git(dir, 'cherry-pick --abort')
  call s:git(dir, 'checkout -q side && git rebase main')
  call assert_equal('side|REBASE', s:line())
  call s:git(dir, 'rebase --abort')
  call s:git(dir, 'bisect start')
  call assert_equal('side|BISECT', s:line())
  call s:git(dir, 'bisect reset')
  call assert_equal('side', s:line())
endfunction

function! Test_worktree() abort
  let dir = s:repository()
  let tree = dir . '-tree'
  call s:git(dir, 'worktree add -q -b in-tree ' . shellescape(tree))
  call s:edit(tree . '/file.txt')
  call assert_equal('in-tree', s:line())
  call assert_equal(tree, branchmanager#info().root)
  " A submodule: the path in .git is relative.
  call mkdir(dir . '/sub')
  call mkdir(dir . '/.git/modules/sub', 'p')
  call writefile(['gitdir: ../.git/modules/sub'], dir . '/sub/.git')
  call writefile(['ref: refs/heads/inner'], dir . '/.git/modules/sub/HEAD')
  call s:edit(dir . '/sub/a.txt')
  call assert_equal('inner', s:line())
endfunction

function! Test_reftable() abort
  let dir = resolve(tempname())
  call mkdir(dir)
  call s:git(dir, 'init -q --ref-format=reftable')
  if v:shell_error
    return
  endif
  call s:git(dir, 'symbolic-ref HEAD refs/heads/main')
  call s:edit(dir . '/a.txt')
  call assert_equal('main', s:line())
  call s:git(dir, 'commit -q --allow-empty -m one && git checkout -q -b tables')
  call assert_equal('tables', s:line())
  call s:git(dir, 'checkout -q --detach')
  call assert_match('^(\x\{7})$', s:line())
endfunction

function! Test_options() abort
  let dir = s:repository()
  call s:git(dir, 'checkout -q -b a-very-long-name-for-a-branch-of-this-repository')
  call s:edit(dir . '/file.txt')
  call assert_equal('a-very-long-name-for-a-branc..', s:line())
  let g:branchmanager_length = 0
  let g:branchmanager_prefix = 'git:'
  call assert_equal('git:a-very-long-name-for-a-branch-of-this-repository', s:line())
  unlet g:branchmanager_length g:branchmanager_prefix
  for option in g:tuner_registry['vim-branch-manager'].options
    call assert_equal('branchmanager#redraw', option.on_change)
    call assert_true(has_key(option, 'default') && has_key(option, 'description'))
  endfor
  call assert_equal('branchmanager#statusline', g:statusquo_parts.branch.text)
endfunction

function! Test_event() abort
  let dir = s:repository()
  call s:edit(dir . '/file.txt')
  let s:events = 0
  augroup test
    autocmd User BranchManagerChanged let s:events += 1
  augroup END
  call branchmanager#check()
  call assert_equal(0, s:events)
  call s:git(dir, 'checkout -q -b other')
  call branchmanager#check()
  call branchmanager#check()
  call assert_equal(1, s:events)
  autocmd! test
  " A command run from Vim.
  silent execute '!cd ' . shellescape(dir, 1) . ' && git checkout -q main'
  call assert_equal('main', branchmanager#name())
endfunction

" The French texts: README.fr.md, the help (same tags as in English), and the
" descriptions of the options shown by vim-tuner.
function! Test_french() abort
  let tags = {}
  for ext in ['txt', 'frx']
    let tags[ext] = []
    let file = glob(s:root . '/doc/*.' . ext)
    for line in readfile(file)
      call assert_true(strdisplaywidth(line) <= 80, file . ': ' . line)
      call assert_notmatch('[^\x01-\x7e]', line, file)
      call substitute(line, '\%(^\|\s\)\*\zs[^* \t|]\+\ze\*\%(\s\|$\)', '\=add(tags[ext], submatch(0))', 'g')
    endfor
  endfor
  call assert_equal(uniq(sort(tags.txt)), uniq(sort(tags.frx)))
  call assert_true(filereadable(s:root . '/README.fr.md'))
  for spec in values(get(g:, 'tuner_registry', {}))
    for item in [spec] + get(spec, 'options', [])
      call assert_true(get(item, 'description_fr', '') !=# '', string(item))
      call assert_notmatch('[^\x01-\x7e]', get(item, 'description_fr', ''))
    endfor
  endfor
endfunction

function! Test_ascii() abort
  for file in split(glob(s:root . '/{plugin,autoload,doc,test}/*.{vim,txt,sh}'), "\n")
        \ + [s:root . '/README.md']
    call assert_equal([], filter(readfile(file), 'v:val =~# "[^\\x01-\\x7e]"'), file)
  endfor
endfunction

let s:failed = 0
for s:name in ['Test_branch', 'Test_outside', 'Test_buffers', 'Test_states', 'Test_worktree',
      \ 'Test_reftable', 'Test_options', 'Test_event', 'Test_french', 'Test_ascii']
  let v:errors = []
  try
    call call(s:name, [])
  catch
    call add(v:errors, v:exception . ' @ ' . v:throwpoint)
  endtry
  if empty(v:errors)
    call add(s:results, 'ok   ' . s:name)
  else
    let s:failed += 1
    call add(s:results, 'FAIL ' . s:name)
    call extend(s:results, map(copy(v:errors), '"     " . v:val'))
  endif
endfor
call add(s:results, printf('%s -- Vim %d.%d', s:failed ? 'FAILED' : 'PASSED',
      \ v:version / 100, v:version % 100))
if $BRANCHMANAGER_TEST_OUT !=# ''
  call writefile(s:results, $BRANCHMANAGER_TEST_OUT)
endif
if s:failed
  cquit!
endif
qall!
