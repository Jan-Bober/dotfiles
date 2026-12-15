# ==============================================================================
# fzf
# ==============================================================================

# whence -p forces a real PATH lookup, ignoring aliases/functions
# (plain `command -v` in zsh matches aliases too, e.g. `alias fd=fdfind`,
# which gave a false positive and broke Ctrl-T with "command not found: fd")
if whence -p fd >/dev/null 2>&1; then
  export FZF_DEFAULT_COMMAND='fd --type f --hidden --strip-cwd-prefix'
elif whence -p fdfind >/dev/null 2>&1; then
  # note: fd is fdfind on Ubuntu/Pop!_OS
  export FZF_DEFAULT_COMMAND='fdfind --type f --hidden --strip-cwd-prefix'
fi

# Ctrl-T uses fd
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"

# bat is named batcat on Ubuntu/Pop!_OS, bat elsewhere
if whence -p bat >/dev/null 2>&1; then
  _fzf_bat_cmd='bat'
elif whence -p batcat >/dev/null 2>&1; then
  _fzf_bat_cmd='batcat'
else
  _fzf_bat_cmd='cat'
fi

# Compact UI (window styling only — no --preview here, since this
# applies to Ctrl-R/completion too, where {} isn't a filename)
export FZF_DEFAULT_OPTS="
  --height=60%
  --layout=reverse
  --border=rounded
  --preview-window=right:65%:wrap:border-left
"

# File preview for Ctrl-T: syntax-highlighted file contents, tree for dirs
# (resolved bat/batcat/cat command, not the interactive alias — the
# preview runs in a subshell that won't see your aliases)

export FZF_CTRL_T_OPTS="--preview '
  if [ -d {} ]; then
    eza --tree --icons --level=2 --color=always {}
  else
    $_fzf_bat_cmd --style=numbers --color=always {} 2>/dev/null || cat {}
  fi
' \
--bind 'ctrl-f:preview-page-down,ctrl-b:preview-page-up,ctrl-d:preview-half-page-down,ctrl-u:preview-half-page-up' \
--header 'Prev: [^f/^b] Dn/Up | [^d/^u] 1/2 '
--header-first
--prompt ';>'
"

# Ctrl+F: file picker excluding hidden files (same preview as Ctrl-T)
_fzf_file_no_hidden() {
  local cmd result
  cmd="${FZF_DEFAULT_COMMAND/--hidden /}"
  result=$(eval "${cmd:-find . -type f}" | fzf ${(z)FZF_CTRL_T_OPTS}) && LBUFFER+="$result"
  zle reset-prompt
}
zle -N _fzf_file_no_hidden
bindkey '^F' _fzf_file_no_hidden

