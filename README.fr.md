# vim-branch-manager

[English](README.md) | Français

**La branche Git de votre fichier, dans la barre d'état.** Aucun programme
n'est lancé : Vim n'est jamais ralenti. Pour tous les Vim depuis 8.0.

![la branche dans la barre d'état](assets/demo.gif)

- **Toujours la bonne** : chaque fenêtre montre la branche de son propre
  fichier, dans les worktrees et les sous-modules aussi.
- **Ce qui est en cours** : `main|MERGE`, `REBASE`, `PICK`, `REVERT`, `BISECT`.
- **Pas de branche ?** Le commit : `(1a2b3c4)`.
- **Léger** : il lit les fichiers du dossier `.git`, et seulement quand quelque
  chose a pu changer.
- **Marche avec
  [vim-status-quo](https://github.com/Alexiisgrd/vim-status-quo)**, sans rien
  régler, ou dans votre propre `'statusline'`.
- **Marche avec [vim-tuner](https://github.com/Alexiisgrd/vim-tuner)** : les
  options sont dans `:Tuner`. Aucun des deux n'est nécessaire.
- **ASCII simple**, et aucune couleur à lui.
- Testé sur Vim 8.0.0000 et sur Vim 9.

## Captures d'écran

Deux dépôts, dont un avec une fusion en cours :

![deux dépôts](assets/windows.png)

| Les options dans vim-tuner | Vim 8.0.0000, seul, dans `'statusline'` |
| --- | --- |
| ![tuner](assets/tuner.png) | ![Vim 8.0](assets/vim80.png) |

## Installation

Le dépôt suit l'organisation habituelle des plugins : toutes les méthodes
conviennent.

### [Pathogen](https://github.com/tpope/vim-pathogen)

```sh
cd ~/.vim/bundle
git clone https://github.com/Alexiisgrd/vim-branch-manager.git
```

Lancez ensuite `:Helptags` une fois pour créer les index de l'aide.

### Paquets natifs de Vim 8

Aucun gestionnaire de plugins n'est nécessaire (voir `:help packages`) :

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

Puis `:PlugInstall`.

### [Vundle](https://github.com/VundleVim/Vundle.vim)

```vim
Plugin 'Alexiisgrd/vim-branch-manager'
```

Puis `:PluginInstall`.

### [minpac](https://github.com/k-takata/minpac)

```vim
call minpac#add('Alexiisgrd/vim-branch-manager')
```

Puis `:call minpac#update()`.

### [dein.vim](https://github.com/Shougo/dein.vim)

```vim
call dein#add('Alexiisgrd/vim-branch-manager')
```

Puis `:call dein#install()`.

### À la main

Copiez `plugin/`, `autoload/` et `doc/` dans `~/.vim/` (ou `vimfiles\` sous
Windows), puis lancez `:helptags ~/.vim/doc`.

## Utilisation

Avec vim-status-quo, la branche est là tout de suite. Sans lui, ajoutez-la à
votre propre barre d'état :

```vim
set laststatus=2
set statusline=%{branchmanager#statusline()}\ %f\ %m%=%l:%c
```

`:BranchManager` affiche la branche, ce qui est en cours et le dossier du
dépôt.

Une branche changée dans un autre terminal s'affiche quand Vim reprend le
focus, si votre terminal le signale, sinon après la touche suivante et une
pause de `'updatetime'` (4 secondes par défaut).

## Configuration

Les valeurs par défaut :

```vim
let g:branchmanager_prefix = ''     " texte devant le nom, par ex. 'git:'
let g:branchmanager_length = 30     " nom le plus long, 0 : pas de limite
let g:branchmanager_state = 1       " montrer MERGE, REBASE...
```

## Dans votre propre plugin

```vim
let branch = get(g:, 'loaded_branchmanager', 0) ? branchmanager#name() : ''
```

`branchmanager#info()` donne aussi l'état et les dossiers du dépôt, et
l'événement `User BranchManagerChanged` dit quand redessiner. Voir `:help
branchmanager-functions@fr`.

## Lancer les tests

```sh
test/run.sh                 # avec le vim de votre PATH
test/run.sh /path/to/vim    # avec un autre Vim, par exemple un Vim 8.0.0000
```

Les tests ont besoin de la commande `git` ; ils travaillent dans des dossiers
temporaires.

## Licence

MIT, voir [LICENSE](LICENSE).
