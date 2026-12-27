# vim-branch-manager

English | [French](README.fr.md)

**The Git branch of your file, in the status line.** No program is run, so Vim
is never slowed down. For every Vim from 8.0 on.

![the branch in the status line](assets/demo.gif)

- **Always the right one**: each window shows the branch of its own file, in
  worktrees and submodules too.
- **What is in progress**: `main|MERGE`, `REBASE`, `PICK`, `REVERT`, `BISECT`.
- **No branch?** The commit: `(1a2b3c4)`.
- **Light**: it reads the files of the `.git` folder, and only when something
  may have changed.
- **Works with [vim-status-quo](https://github.com/Alexiisgrd/vim-status-quo)**,
  with nothing to set, or in your own `'statusline'`.
- **Works with [vim-tuner](https://github.com/Alexiisgrd/vim-tuner)**: the
  options show up in `:Tuner`. Neither of them is needed.
- **Plain ASCII**, and no color of its own.
- Tested on Vim 8.0.0000 and on Vim 9.

## Screenshots

Two repositories, one with a merge in progress:

![two repositories](assets/windows.png)

| The options in vim-tuner | Vim 8.0.0000, alone, in `'statusline'` |
| --- | --- |
| ![tuner](assets/tuner.png) | ![Vim 8.0](assets/vim80.png) |

## Installation

The repository follows the standard plugin layout, so any method works.

### [Pathogen](https://github.com/tpope/vim-pathogen)

```sh
cd ~/.vim/bundle
git clone https://github.com/Alexiisgrd/vim-branch-manager.git
```

Then run `:Helptags` once to build the help tags.

### Vim 8 native packages

No plugin manager needed (see `:help packages`):

```sh
mkdir -p ~/.vim/pack/plugins/start
cd ~/.vim/pack/plugins/start
git clone https://github.com/Alexiisgrd/vim-branch-manager.git
vim -u NONE -c 'helptags vim-branch-manager/doc' -c q
```

### [vim-plug](https://github.com/junegunn/vim-plug)

```vim
Plug 'Alexiisgrd/vim-branch-manager'
```

Then `:PlugInstall`.

### [Vundle](https://github.com/VundleVim/Vundle.vim)

```vim
Plugin 'Alexiisgrd/vim-branch-manager'
```

Then `:PluginInstall`.

### [minpac](https://github.com/k-takata/minpac)

```vim
call minpac#add('Alexiisgrd/vim-branch-manager')
```

Then `:call minpac#update()`.

### [dein.vim](https://github.com/Shougo/dein.vim)

```vim
call dein#add('Alexiisgrd/vim-branch-manager')
```

Then `:call dein#install()`.

### Manually

Copy `plugin/`, `autoload/` and `doc/` into `~/.vim/` (or `vimfiles\` on
Windows), then run `:helptags ~/.vim/doc`.

## Usage

With vim-status-quo, the branch is there at once. Without it, add it to your own
status line:

```vim
set laststatus=2
set statusline=%{branchmanager#statusline()}\ %f\ %m%=%l:%c
```

`:BranchManager` shows the branch, what is in progress and the folder of the
repository.

A branch changed in another terminal shows when Vim gets the focus, if your
terminal tells it, or else after the next key you press and a pause of
`'updatetime'` (4 seconds by default).

## Configuration

These are the defaults:

```vim
let g:branchmanager_prefix = ''     " text before the name, e.g. 'git:'
let g:branchmanager_length = 30     " longest name, 0 for no limit
let g:branchmanager_state = 1       " show MERGE, REBASE...
```

## In your own plugin

```vim
let branch = get(g:, 'loaded_branchmanager', 0) ? branchmanager#name() : ''
```

`branchmanager#info()` also gives the state and the folders of the repository,
and the event `User BranchManagerChanged` tells when to draw again. See
`:help branchmanager-functions`.

## Running the tests

```sh
test/run.sh                 # with the vim in your PATH
test/run.sh /path/to/vim    # with another Vim, e.g. a Vim 8.0.0000 build
```

The tests need the `git` command; they work in temporary folders.

## License

MIT, see [LICENSE](LICENSE).
