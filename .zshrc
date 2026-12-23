# Locale
# On macOS, gettext falls back to the system language when no locale variable is set.
# Plain C would also make the character encoding ASCII and break Japanese text.
export LANG=C.UTF-8

# Prompt
setopt prompt_subst
setopt prompt_percent
setopt transient_rprompt
autoload -U colors
colors

EXIT_PROMPT="%(?.%?.%{%B%}%K{red}%?%{%k%}%{%b%}"
PROMPT="%{${fg[green]}%}%(!.#.$)%{${reset_color}%} "
RPROMPT='[%~]$(vcs_info_with_color)$EXIT_PROMPT'

# Aliases
alias be='bundle exec'
alias g='git'
alias n='npm'
alias r='rails'
alias e='ember'
alias vi='nvim'
alias dc='docker compose'
alias reload='source ~/.zshrc'
alias nom='npm cache clear && rm -rf node_modules && npm install'
alias nombom='npm cache clear && bower cache clean && rm -rf node_modules bower_components && npm install && bower install'

alias -g C="| pbcopy"
alias -g J="| jq ."
alias -g L="| lv"
alias -g V='| vi -R -'

# History
HISTFILE=~/.zsh_history
HISTSIZE=10000000
SAVEHIST=$HISTSIZE
setopt extended_history
setopt hist_ignore_all_dups
setopt hist_ignore_space
setopt hist_reduce_blanks
# Shares history between running shells. zshoptions(1) treats it, INC_APPEND_HISTORY
# and INC_APPEND_HISTORY_TIME as mutually exclusive.
setopt share_history

# VSC
autoload -Uz add-zsh-hook
autoload -Uz vcs_info
zstyle ':vcs_info:*' formats '(%s)-%b'
zstyle ':vcs_info:*' actionformats '(%s)-%b|%a'

function _precmd_vcs_info() {
  LANG=en_US.UTF-8 vcs_info
}
add-zsh-hook precmd _precmd_vcs_info
function vcs_info_with_color() {
  if [[ -n "${vcs_info_msg_0_}" ]]; then
    echo "%{${fg[green]}%}[%{${reset_color}%}%{${fg[green]}%}${vcs_info_msg_0_}%{${reset_color}%}%{${fg[green]}%}]%{${reset_color}%}"
  fi
}

# Keep only the first occurrence of each PATH entry: brew shellenv and the like run
# again here after ~/.zprofile, and in shells started from another shell.
typeset -U path

# Homebrew: Apple Silicon, Intel macOS, Linux. Skipped when ~/.zprofile or the parent
# shell has already run brew shellenv, which exports everything it sets.
if [[ -z $HOMEBREW_PREFIX || ${path[(Ie)$HOMEBREW_PREFIX/bin]} -eq 0 ]]; then
  for brew_bin in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
    if [[ -x $brew_bin ]]; then
      eval "$($brew_bin shellenv)"
      break
    fi
  done
  unset brew_bin
fi

# pinentry-curses / pinentry-tty はこの端末からパスフレーズを読む
export GPG_TTY=$TTY

# pass の <dir> 以下の各エントリを、ファイル名を大文字にした環境変数にしてコマンドを実行する。
# 値はサブシェルの環境にだけ置き、ファイルには書き出さない。
# コマンドを 1 つの文字列で渡したときは、`&&` などを使えるようにシェルとして解釈する。
function pass_run() {
  emulate -L zsh

  if (( $# < 2 )); then
    print -u2 "使用法: pass_run <pass のディレクトリ> <コマンド...>"
    print -u2 "例: pass_run my-app bin/rails server"
    print -u2 "例: pass_run my-app \"docker compose up -d && docker compose logs -f\""
    return 1
  fi

  local store=${PASSWORD_STORE_DIR:-$HOME/.password-store}
  local dir=${1%/}; shift
  if [[ ! -d $store/$dir ]]; then
    print -u2 "エラー: ディレクトリが見つかりません: $store/$dir"
    return 1
  fi

  (
    local file entry name value
    for file in $store/$dir/**/*.gpg(N.); do
      entry=${${file#$store/}%.gpg}
      name=${${entry:t}:u}
      if [[ ! $name =~ '^[A-Z_][A-Z0-9_]*$' ]]; then
        print -u2 "エラー: 環境変数名にできません: $entry"
        exit 1
      fi
      if ! value=$(pass show "$entry"); then
        print -u2 "エラー: 復号できません: $entry"
        exit 1
      fi
      export "$name=${value//$'\r'/}"
      print -u2 "✅ $entry -> $name"
    done

    if (( $# == 1 )); then
      eval "$1"
    else
      "$@"
    fi
  )
}

# Source the script an init command prints (rbenv init, direnv hook, ...), kept in
# ~/.cache/zsh and printed again only when the command's resolved path (it changes
# with each Homebrew upgrade) or the arguments change. Running these commands is
# most of the startup time otherwise.
function source_init_cached {
  local name=$1; shift
  local cache=${XDG_CACHE_HOME:-$HOME/.cache}/zsh/$name.zsh
  local key="${commands[$1]:A} $*"
  if [[ ! -s $cache || ! -s $cache.key || "$(<$cache.key)" != "$key" ]]; then
    mkdir -p ${cache:h}
    "$@" >| $cache || return
    print -r -- "$key" >| $cache.key
  fi
  source $cache
}

# Others
# --no-rehash: rebuilding the shims takes longer than the rest of startup, and both
# tools already rehash after installing a version or a gem/package with a command.
## rbenv
if (( $+commands[rbenv] )); then
  source_init_cached rbenv rbenv init - --no-rehash zsh
fi
## pyenv
export PYENV_ROOT="$HOME/.pyenv"
[[ -d $PYENV_ROOT/bin ]] && path=($PYENV_ROOT/bin $path)
if (( $+commands[pyenv] )); then
  source_init_cached pyenv pyenv init - --no-rehash zsh
fi
## z
if [[ -n $HOMEBREW_PREFIX && -r $HOMEBREW_PREFIX/etc/profile.d/z.sh ]]; then
  source $HOMEBREW_PREFIX/etc/profile.d/z.sh
fi
## Go
export GOPATH=~
[[ -d $GOPATH/bin ]] && path+=($GOPATH/bin)
## Git
export EDITOR=nvim # not `vi`
## Packages installed via brew
path=(/usr/local/bin $path)
[[ -d ~/.yarn/bin ]] && path=(~/.yarn/bin $path)
[[ -d ~/.local/bin ]] && path=(~/.local/bin $path)

# Per-OS and WSL settings. Loaded before compinit so that they can extend fpath.
# DOTFILES is the repository this file is symlinked from.
DOTFILES=${${(%):-%x}:A:h}
case $OSTYPE in
  darwin*) source $DOTFILES/zsh/darwin.zsh ;;
  linux*)  source $DOTFILES/zsh/linux.zsh ;;
esac
if [[ -n $WSL_DISTRO_NAME ]]; then
  source $DOTFILES/zsh/wsl.zsh
fi

# Completion
if [[ -n $HOMEBREW_PREFIX ]]; then
  fpath=($HOMEBREW_PREFIX/share/zsh/site-functions $fpath)
  if [[ -d $HOMEBREW_PREFIX/share/zsh-completions ]]; then
    fpath=($HOMEBREW_PREFIX/share/zsh-completions $fpath)
  fi
fi
zstyle ':completion:*:default' menu select=2
if [[ -d $GOPATH/src/github.com/motemen/ghq/zsh ]]; then
  fpath=($GOPATH/src/github.com/motemen/ghq/zsh $fpath)
fi
# Docker Desktop's CLI completions
if [[ -d ~/.docker/completions ]]; then
  fpath=(~/.docker/completions $fpath)
fi
# Completions installed per user (e.g. sentry's _sentry)
fpath=($HOME/.local/share/zsh/site-functions $fpath)
autoload -Uz compinit
# The full check (insecure directories, new completion functions) runs once a day;
# otherwise compinit -C loads the saved dump as it is.
zcompdump_fresh=(${ZDOTDIR:-$HOME}/.zcompdump(N.mh-24))
if (( $#zcompdump_fresh )); then
  compinit -C
else
  compinit
fi
unset zcompdump_fresh

zstyle ':completion:*' list-colors 'di=34' 'ln=35' 'so=32' 'ex=31' 'bd=46;34' 'cd=43;34'

# direnv
if (( $+commands[direnv] )); then
  source_init_cached direnv direnv hook zsh
fi

# fzf: Ctrl-R history, Ctrl-T files, Alt-C directories
if (( $+commands[fzf] )); then
  # Without a terminal (`zsh -i -c` run by a tool), the script fails to restore the
  # zle option it saved and prints "can't change option: zle"; there is nothing to
  # bind keys for there anyway.
  if { : >/dev/tty } 2>/dev/null; then
    source_init_cached fzf fzf --zsh
  fi
  if (( $+commands[fd] )); then
    export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
    export FZF_CTRL_T_COMMAND=$FZF_DEFAULT_COMMAND
    export FZF_ALT_C_COMMAND='fd --type d --hidden --exclude .git'
  fi
  # Ctrl-]: cd to a repository cloned with ghq
  if (( $+commands[ghq] )); then
    function fzf-ghq-cd {
      local dir
      dir=$(ghq list --full-path | fzf --scheme=path) || { zle reset-prompt; return }
      BUFFER="cd ${(q)dir}"
      zle accept-line
    }
    zle -N fzf-ghq-cd
    bindkey -M emacs '^]' fzf-ghq-cd
    bindkey -M viins '^]' fzf-ghq-cd
  fi
fi

# delta: syntax-highlighted diffs for git, where it is installed
if (( $+commands[delta] )); then
  export GIT_PAGER=delta
fi

# Settings for this machine only, kept out of the repository
for f in ~/.zsh.d/*(N.); do
  source "$f"
done
unset f

# Suggestions from history, accepted with the right arrow key
if [[ -n $HOMEBREW_PREFIX && -r $HOMEBREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]]; then
  source $HOMEBREW_PREFIX/share/zsh-autosuggestions/zsh-autosuggestions.zsh
fi
# Must come last: it wraps the widgets defined before it.
# https://github.com/zsh-users/zsh-syntax-highlighting/blob/master/INSTALL.md
if [[ -n $HOMEBREW_PREFIX && -r $HOMEBREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]; then
  source $HOMEBREW_PREFIX/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
fi
