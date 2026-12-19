#!/usr/bin/env bash
#
# cmux — native macOS terminal emulator (libghostty) hosting tmux sessions.
# App binary is installed via Brewfile (`cask 'cmux'`).
# Links legacy fallback settings.json without overwriting cmux's managed cmux.json.

set -euo pipefail

if [ "$(uname -s)" != "Darwin" ]; then
  exit 0
fi

DOTFILES_DIR="$(cd "$(dirname "$0")/.." && pwd -P)"
SRC="$DOTFILES_DIR/cmux/settings.json"
DST="$HOME/.config/cmux/settings.json"

mkdir -p "$(dirname "$DST")"
if [ ! -e "$DST" ] || [ -L "$DST" ]; then
  ln -sfn "$SRC" "$DST"
fi
