#!/usr/bin/env bash
#
# Install VS Code extensions idempotently when the `code` CLI is available.

set -euo pipefail

if ! command -v code >/dev/null 2>&1; then
  exit 0
fi

installed="$(code --list-extensions 2>/dev/null || true)"

# Run `code --list-extensions` to check current extensions
CODE_EXTENSIONS=(
  TsumiNa.Seti-theme
  donjayamanne.githistory
  esbenp.prettier-vscode
  github.vscode-github-actions
  GitHub.vscode-pull-request-github
  ms-python.python
  ms-vscode.atom-keybindings
  qinjia.seti-icons
  sensourceinc.vscode-sql-beautify
  vscodevim.vim
)

for ext in "${CODE_EXTENSIONS[@]}"; do
  if ! printf '%s\n' "$installed" | grep -qi "^${ext}$"; then
    code --install-extension "$ext" || true
  fi
done
