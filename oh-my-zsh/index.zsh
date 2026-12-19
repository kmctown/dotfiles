export ZSH=~/.oh-my-zsh

ZSH_THEME="agnoster"
DEFAULT_USER=$(whoami)

plugins=(docker git yarn z)

[ -f $ZSH/oh-my-zsh.sh ] && source $ZSH/oh-my-zsh.sh

# Work around upstream oh-my-zsh `z` plugin bug: `_zshz_zle_completion_widget`
# binds Tab globally and returns early whenever LBUFFER ends with a space after
# any `/...` or `~...` path — swallowing Tab for ALL commands (cp, ls, cat, etc.),
# not just `z`. Restrict that early return to `z` invocations only.
if (( $+functions[_zshz_zle_completion_widget] )); then
  _zshz_zle_completion_widget() {
    setopt LOCAL_OPTIONS EXTENDED_GLOB NO_KSH_ARRAYS NO_SH_WORD_SPLIT
    local cmd=${ZSHZ_CMD:-${_Z_CMD:-z}}
    if [[ $LBUFFER == ${cmd}\ * ]]; then
      if [[ $LBUFFER[-1] == ' ' && ${${LBUFFER% }##* } == [/~]* ]]; then
        return
      fi
      if [[ $LBUFFER == ${cmd}\ *\ * ]]; then
        local after=${LBUFFER#${cmd} }
        local -a parts option_parts search_parts
        local p past_options=0
        parts=( ${(z)after} )
        for p in $parts; do
          if (( ! past_options )) && [[ $p == (--|-[cehlrRtx]##|--add|--complete|--help) ]]; then
            option_parts+=( $p )
            [[ $p == -- ]] && past_options=1
          else
            past_options=1
            search_parts+=( $p )
          fi
        done
        if (( ${#search_parts} > 1 )); then
          LBUFFER="${cmd}${option_parts:+ ${(j: :)option_parts}} ${(j:*:)search_parts}"
        fi
      fi
    fi
    zle ${ZSHZ[TAB_BINDING]:-expand-or-complete}
  }
fi

# Override agnoster prompt to always show kmc@hostname
prompt_context() {
  prompt_segment black default "kmc@%m"
}
