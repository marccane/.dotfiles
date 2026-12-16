# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:/usr/local/bin:$PATH

# Path to your oh-my-zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time oh-my-zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
ZSH_THEME="robbyrussell"

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
# zstyle ':omz:update' frequency 13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(git)

source $ZSH/oh-my-zsh.sh

# User configuration

# Remove oh-my-zsh's `md` alias (mkdir -p) — defined in lib/directories.zsh
unalias md 2>/dev/null

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='mvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch x86_64"

# Code Chat Viewer — override output folder for generated chat HTMLs + dashboard
export CODE_CHAT_VIEWER_DIR="~/.CodeChatViewer"

# Set personal aliases, overriding those provided by oh-my-zsh libs,
# plugins, and themes. Aliases can be placed here, though oh-my-zsh
# users are encouraged to define aliases within the ZSH_CUSTOM folder.
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"

###########
#REMEMBER not to use relative paths when referencing files so a config reload can be done from anywhere!
###########

# Lines configured by zsh-newuser-install
HISTFILE=~/.histfile
HISTSIZE=100000
SAVEHIST=100000
setopt autocd
bindkey -e

# key bindings
bindkey "^H" backward-delete-word

# End of lines configured by zsh-newuser-install
# The following lines were added by compinstall
zstyle :compinstall filename "~/.zshrc"

autoload -Uz compinit
compinit
# End of lines added by compinstall

# Tab-completion for the `dotfiles` bare-repo alias.
# zsh's _git finds the repo by running plain `git` from the current dir, which
# fails here (there is no .git under $HOME). So we wrap _git and export
# GIT_DIR/GIT_WORK_TREE for the duration of completion only — scoped to the
# completer, it does not leak into the interactive shell.
_dotfiles_complete() { local -x GIT_DIR="$HOME/.dotfiles" GIT_WORK_TREE="$HOME"; _git }
compdef _dotfiles_complete dotfiles

#PROMPT='%m:%1~ %n%#'

# Per-box colour for the current folder in the prompt, so boxes are easy to tell apart.
# Values are 256-colour indexes; preview them all with:
#   for i in {0..255}; do print -nP "%F{$i}${(l:4:)i}%f"; (( i % 16 == 15 )) && print; done
# A box not listed in by_host gets a fixed colour from palette, picked by hashing its name.
() {
	local -A by_host=(
		portege 214
		ArchTorre 141
	)
	local -a palette=(226 51 33 201)  # yellow cyan blue magenta
	local host=${HOST%%.*} color c
	color=${by_host[$host]}
	if [[ -z $color ]]; then
		local -i h=0
		for c in ${(s::)host}; do (( h = (h * 31 + #c) % 65521 )); done
		color=${palette[h % $#palette + 1]}
	fi
	local new="%F{$color}"
	PROMPT=${PROMPT/"%{$fg[cyan]%}"/$new}
}

# Environment (used to live in ~/.profile, which only this file sourced)
export PATH=$HOME/.scripts/prio:$PATH
export PATH=$PATH:$HOME/.scripts
export PATH=$PATH:$HOME/.local/bin
export PATH=$PATH:$HOME/canethings
export PATH=$PATH:$HOME/.cargo/bin
export PATH=$PATH:$HOME/.local/share/gem/ruby/3.0.0/bin

export DEVKITPRO=/opt/devkitpro
export DEVKITARM=/opt/devkitpro/devkitARM
export DEVKITPPC=/opt/devkitpro/devkitPPC

export NIHSTRO=$HOME/canethings/nihstro/build
export AEMSTRO=$HOME/canethings/aemstro

export VITASDK=/usr/local/vitasdk
export PATH=$PATH:$VITASDK/bin # add vitasdk tool to $PATH

export SCALA_HOME=/usr/local/share/scala
export PATH=$PATH:$SCALA_HOME/bin

export GOBIN=$HOME/go/bin
export GOPATH=$HOME/go

export MAKEFLAGS="-j$(nproc)"
export RUSTFLAGS="-C link-arg=-fuse-ld=lld"

# Aliases, split by tier (see the top of ~/.aliases). A machine loads the tier
# files it has checked out, then the file for its distro, then its private one.
for _aliases_file in ~/.aliases ~/.aliases.basic ~/.aliases.full; do
	[[ -r $_aliases_file ]] && source $_aliases_file
done
unset _aliases_file
[[ -f /etc/arch-release && -r ~/.aliases.arch ]] && source ~/.aliases.arch
[[ -f /etc/debian_version && -r ~/.aliases.debian ]] && source ~/.aliases.debian
if [[ -a ~/.aliases_private ]]; then
	source ~/.aliases_private
fi
[[ -f ~/.zshrc_secrets ]] && source ~/.zshrc_secrets

#if command -v fastfetch &>/dev/null; then
#    fastfetch
#elif command -v neofetch &>/dev/null; then
#    neofetch
#fi

if which pyenv > /dev/null; then
	PATH=$(pyenv root)/shims:$PATH
	export PYENV_ROOT="$HOME/.pyenv"
	command -v pyenv >/dev/null || export PATH="$PYENV_ROOT/bin:$PATH"
	eval "$(pyenv init -)"
fi

# >>> claude-auto-retry (opt-in) >>>
# Opt-in wrapper for the local claude-auto-retry fork (~/repos/claude-auto-retry).
# This intentionally does NOT override `claude` — your default `claude` is
# untouched. Run `claude-retry ...` when you want the auto-retry behavior.
# The env var is scoped to this one command, so it never leaks into your shell.
claude-retry() {
  CLAUDE_AUTO_RETRY_ACTIVE=1 node "$HOME/repos/claude-auto-retry/src/launcher.js" "$@"
}
# <<< claude-auto-retry (opt-in) <<<

export BEFORE_SUSPEND_KEEP=10
