# =========================================================
# Command replacements
# =========================================================

# Better ls
alias ls='eza --icons'

# Detailed listing
alias ll='eza -lh --icons --git'

# Detailed listing including hidden files
alias la='eza -lah --icons --git'

# Tree view
alias tree='eza --tree --icons'

# Reuse ls completions for eza (avoids defining a separate completion function)
compdef eza=ls

# Better cat (Termux/Arch/macOS use `bat`; Debian/Ubuntu use `batcat`)
if whence -p bat >/dev/null 2>&1; then
  alias cat='bat'
elif whence -p batcat >/dev/null 2>&1; then
  alias cat='batcat'
fi

# fd (Termux/Arch/macOS use `fd`; Debian/Ubuntu use `fdfind`)
if ! whence -p fd >/dev/null 2>&1 && whence -p fdfind >/dev/null 2>&1; then
  alias fd='fdfind'
fi

# Power off (only on non-Termux or rooted Android where poweroff exists)
if [[ -z "$PREFIX" ]] && whence -p poweroff >/dev/null 2>&1; then
  alias po='poweroff'
fi

# =========================================================
# Core utilities
# =========================================================

alias grep='rg --color=auto'
alias diff='diff --color=auto'
alias df='df -h'

# =========================================================
# Navigation
# =========================================================
#
# leaving for possible future changes

# =========================================================
# Editor
# =========================================================

alias vim='nvim'

# =========================================================
# Git
# =========================================================

# alias glog='PAGER="less -F -X" git log' 
# # -F quit if one screen, -X no clear on exit
# alias gadog='PAGER="less -F -X" git log --all --decorate --oneline --graph'
# alias dotfiles='git --git-dir=$HOME/.dotfiles --work-tree=$HOME'
#
# =========================================================
# Tools 
# =========================================================

if [[ -n "$PREFIX" ]] && whence -p termux-open >/dev/null 2>&1; then
  alias pdf='termux-open'
elif whence -p zathura >/dev/null 2>&1; then
  alias pdf='zathura'
fi

