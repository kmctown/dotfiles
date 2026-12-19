#!/usr/bin/env bash
#
# Link Zed editor settings into ~/.config/zed/settings.json.

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "$0")/.." && pwd -P)"
SRC="$DOTFILES_DIR/zed/settings.json"
DST="$HOME/.config/zed/settings.json"

mkdir -p "$(dirname "$DST")"
if [ -f "$DST" ] && [ ! -L "$DST" ] && ! cmp -s "$SRC" "$DST"; then
  mv "$DST" "${DST}.bak"
fi
ln -sfn "$SRC" "$DST"
