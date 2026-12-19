# Case-insensitive (both directions), partial-word, and substring completion
# (matches oh-my-zsh's matcher-list instead of clobbering it)
zstyle ':completion:*' matcher-list 'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' 'r:|=*' 'l:|=* r:|=*'

# Interactive arrow-key completion menu
zstyle ':completion:*:*:*:*:*' menu select

# pasting with tabs doesn't perform completion
zstyle ':completion:*' insert-tab pending
