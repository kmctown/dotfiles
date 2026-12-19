(( $+commands[ntm] )) && eval "$(ntm shell zsh)"

# Gemini CLI retired 2026-06-18. The third wizard is the Antigravity CLI (agy).
# As in ACFS, `gmi` now launches agy pinned to Gemini 4 Neon (XHigh) with
# auto-approve. This must come after `ntm shell zsh`, which still emits the
# old `gmi='gemini --yolo'` alias.
(( $+commands[agy] )) && alias gmi='agy --model "Gemini 4 Neon (XHigh)" --dangerously-skip-permissions'
