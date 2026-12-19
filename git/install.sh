#!/usr/bin/env bash
#
# Install GitHub CLI extensions (e.g. gh-stack) when gh is installed and authenticated.

set -euo pipefail

if ! command -v gh >/dev/null 2>&1; then
  exit 0
fi

# Skip quietly on a brand-new machine before `gh auth login`
if ! gh auth status >/dev/null 2>&1; then
  exit 0
fi

if ! gh extension list 2>/dev/null | grep -q 'github/gh-stack'; then
  gh extension install github/gh-stack || true
fi
