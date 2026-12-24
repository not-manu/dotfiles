# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
# Prompt is handled by starship (see bottom of file), so no oh-my-zsh theme.
ZSH_THEME=""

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
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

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
plugins=(git vi-mode)

# vi-mode configuration
VI_MODE_RESET_PROMPT_ON_MODE_CHANGE=true
VI_MODE_SET_CURSOR=true
KEYTIMEOUT=1

source $ZSH/oh-my-zsh.sh

autoload -Uz select-quoted select-bracketed
zle -N select-quoted
zle -N select-bracketed
for km in viopp visual; do
  for c in {a,i}{\',\",\`}; do
    bindkey -M $km -- $c select-quoted
  done
  for c in {a,i}${(s..)^:-'()[]{}<>bB'}; do
    bindkey -M $km -- $c select-bracketed
  done
done

# User configuration

# export MANPATH="/usr/local/man:$MANPATH"

# You may need to manually set your language environment
# export LANG=en_US.UTF-8

# Preferred editor for local and remote sessions
# if [[ -n $SSH_CONNECTION ]]; then
#   export EDITOR='vim'
# else
#   export EDITOR='nvim'
# fi

# Compilation flags
# export ARCHFLAGS="-arch $(uname -m)"

# Set personal aliases, overriding those provided by Oh My Zsh libs,
# plugins, and themes. Aliases can be placed here, though Oh My Zsh
# users are encouraged to define aliases within a top-level file in
# the $ZSH_CUSTOM folder, with .zsh extension. Examples:
# - $ZSH_CUSTOM/aliases.zsh
# - $ZSH_CUSTOM/macos.zsh
# For a full list of active aliases, run `alias`.
#
# Example aliases
# alias zshconfig="mate ~/.zshrc"
# alias ohmyzsh="mate ~/.oh-my-zsh"
# zsh stuff
ZLE_RPROMPT_INDENT=0  # remove padding from the right

export PATH="$HOME/.opencode/bin:$PATH"
alias 'ocd'='opencode --yolo'
alias 'opencode-native'='OPENCODE_CLI_CONFIG_CONTENT='\''{"plugins":[{"package":"/Users/manu/Documents/Projects/not-manu/Forks/opencode-vim/native","options":{"modeIndicator":"compact"}}]}'\'' opencode-native'
alias 'ocn'='opencode-native'

# `oc` wraps opencode so `oc patch` runs the smile-logo rebuild script
function oc() {
  if [[ "${1:-}" == "patch" ]]; then
    shift
    bash "$HOME/.dotfiles/config/opencode/rebuild-with-smile.sh" "$@"
  else
    opencode "$@"
  fi
}

# zoxide
eval "$(zoxide init zsh)"

# fzf
source <(fzf --zsh)
export FZF_CTRL_R_OPTS="--layout=reverse --no-info --no-separator --border=none"

# pnpm
export PNPM_HOME="$HOME/Library/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME:"*) ;;
  *) export PATH="$PNPM_HOME:$PATH" ;;
esac
# pnpm end
alias 'pn'='pnpm'

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/.config/bin:$PATH"

# go
export PATH="$HOME/go/bin:$PATH"

# editor
export EDITOR="nvim"

# this isn't default for some reason
export XDG_CONFIG_HOME="$HOME/.config"

# better exiting/qutting
alias ':q'=exit
alias ':qa'=exit
alias 'q'=exit

# lazygit — my fork (vim-style editing); ~/go/bin shadows homebrew's binary
alias 'lg'='lazygit'
alias 'lgup'='go -C ~/Documents/Projects/not-manu/Forks/lazygit install'

# neovim
alias 'n'='nvim'

alias 'h'='hx'

# fastfetch
alias 'nf'='fastfetch'

# python
alias 'python'='python3'

# yazi
alias 'y'='yazi'

alias 'pdf'='tpdf'

# mini tmux — nested tmux (own server/socket) for swapping agent instances in a pane
alias 'mini'='~/.config/tmux/mini.sh'

# Source local overrides (tokens, machine-specific config)
[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local

export EZA_CONFIG_DIR="$HOME/.config/eza"
function _eza() {
  local esc=$'\e' folder=$'\xee\x97\xbf' dir=. arg ignored= dirs=0
  for arg in "$@"; do
    [[ $arg != -* && -d $arg ]] && dir=$arg && (( dirs++ ))
  done
  (( dirs <= 1 )) && ignored=$(git -C "$dir" ls-files --others --ignored --exclude-standard --directory --no-empty-directory 2>/dev/null | rg -v '/.')
  LS_COLORS= command eza --color=always --icons=always --classify=always "$@" |
    LC_ALL=C sed -E "s#${esc}\[(0|39)m/#/${esc}[0m#g; s#(${esc}\[38;2;67;133;190m)[^${esc} -~]+ #\1${folder} #" |
    EZA_IGNORED=$ignored awk '
      BEGIN { n = split(ENVIRON["EZA_IGNORED"], a, "\n"); for (i = 1; i <= n; i++) if (a[i] != "") ign[a[i]] = 1 }
      {
        raw = $0; plain = raw; gsub(/\033\[[0-9;]*m/, "", plain); hit = ""
        for (name in ign) {
          pre = substr(plain, 1, length(plain) - length(name))
          if (length(plain) >= length(name) && substr(plain, length(pre) + 1) == name && (pre == "" || pre ~ / $/)) { hit = name; break }
        }
        if (hit == "") { print raw; next }
        if (match(pre, /[^ -~]+ $/)) hit = substr(pre, RSTART) hit
        keep = length(plain) - length(hit); out = ""; seen = 0; i = 1
        while (seen < keep) {
          c = substr(raw, i, 1)
          if (c == "\033") { match(substr(raw, i), /^\033\[[0-9;]*m/); out = out substr(raw, i, RLENGTH); i += RLENGTH }
          else { out = out c; i++; seen++ }
        }
        print out (hit ~ /\/$/ ? "\033[38;2;46;85;120m" : "\033[38;2;130;129;123m") hit "\033[0m"
      }'
}
function eza() {
  if [[ -t 1 ]]; then
    _eza "$@"
  else
    LS_COLORS= command eza -F "$@"
  fi
}
unalias ls 2>/dev/null
alias ls='eza -1 --group-directories-first'
alias ll='eza -l --git --group-directories-first'
alias la='eza -la --git --group-directories-first'
alias lt='eza --tree --group-directories-first'
alias llt='eza -l --git --sort=modified --time-style=relative'
function lr() { _eza -l --sort=modified --time-style=relative "$@" | tail -n ${LR_COUNT:-20} }

function cd() {
  builtin cd "$@" && eza -1 --group-directories-first
}

# syntax highlighting
source $(brew --prefix)/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# starship
eval "$(starship init zsh)"

# blank line between the typed command and its output
preexec() { _cmd_ran=1; print "" }

# blank line after the output, before the next prompt — only when a command
# actually ran, so the first prompt and post-Ctrl+L stay flush (no awkward gap).
# prepended to precmd_functions so it prints before starship draws the prompt.
_blank_precmd() { [[ -n $_cmd_ran ]] && { print ""; unset _cmd_ran } }
precmd_functions=(_blank_precmd $precmd_functions)

# claude
CLAUDE_SYSTEM_PROMPT_FILE="$HOME/.dotfiles/config/agents/prompts/active.md"

# default claude model
CLAUDE_MODEL="claude-opus-5-5[1m]"

# claude code
claude() {
  mkdir -p "$PWD/.tmp"
  CLAUDE_CODE_TMPDIR="$PWD/.tmp" command claude "$@"
}
alias 'cc'='IS_DEMO=1 CLAUDE_LAUNCHER=cc claude --chrome --model "$CLAUDE_MODEL" --system-prompt-file "$CLAUDE_SYSTEM_PROMPT_FILE"'
alias 'ccd'='claude-trust; IS_DEMO=1 CLAUDE_LAUNCHER=ccd claude --chrome --model "$CLAUDE_MODEL" --dangerously-skip-permissions --system-prompt-file "$CLAUDE_SYSTEM_PROMPT_FILE"'
alias 'ccc'='IS_DEMO=1 CLAUDE_CODE_SIMPLE=1 CLAUDE_LAUNCHER=ccc claude --model "$CLAUDE_MODEL" --dangerously-skip-permissions'

# bun
alias 'bn'='bun'
alias 'bnx'='bunx'

# @antfu/ni — auto-detects pm per project
#   ni / nci / nr / nx / nlx / nu / nun / nup
# install: bun add -g @antfu/ni

# skills
alias 'skills'='bunx skills'
alias 'pai'='pixelarticons'

# open 
alias 'o'='open .'

# server mode (keep awake with lid closed)
alias sm='servermode'

# tmux
alias t='tmux'
alias tn='tmux new-session -s'         # tn <name>  — new named session
alias ta='tmux attach-session -t'      # ta <name>  — attach to named session
alias tl='tmux list-sessions'          # list all sessions
alias tk='tmux kill-session -t'        # tk <name>  — kill a session
alias td='tmux detach'                 # detach from current session

# attach to last session, or create a default one if none exists
function ts() {
  if tmux list-sessions &>/dev/null; then
    tmux attach-session
  else
    tmux new-session -s main
  fi
}

# fuzzy-pick a tmux session to attach to (requires fzf)
function taf() {
  local session
  session=$(tmux list-sessions -F '#{session_name}' 2>/dev/null | fzf --prompt='tmux session: ') && tmux attach-session -t "$session"
}

# The next line updates PATH for the Google Cloud SDK.
if [ -f '/Users/manu/Downloads/google-cloud-sdk/path.zsh.inc' ]; then . '/Users/manu/Downloads/google-cloud-sdk/path.zsh.inc'; fi

# The next line enables shell command completion for gcloud.
if [ -f '/Users/manu/Downloads/google-cloud-sdk/completion.zsh.inc' ]; then . '/Users/manu/Downloads/google-cloud-sdk/completion.zsh.inc'; fi
