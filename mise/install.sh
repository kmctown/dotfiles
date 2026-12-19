#!/usr/bin/env bash
#
# Link global mise tool config and install declared runtimes when mise is present.

set -euo pipefail

if ! command -v mise >/dev/null 2>&1; then
  exit 0
fi

DOTFILES_DIR="$(cd "$(dirname "$0")/.." && pwd -P)"
SRC="$DOTFILES_DIR/mise/config.toml"
DST="$HOME/.config/mise/config.toml"

mkdir -p "$(dirname "$DST")"
if [ ! -e "$DST" ] || [ -L "$DST" ]; then
  ln -sfn "$SRC" "$DST"
fi

mise install --yes || true
