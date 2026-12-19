#!/usr/bin/env bash
#
# Install and auto-update Compound Engineering across installed AI coding
# harnesses (Antigravity, Codex, Claude Code) via a per-user macOS LaunchAgent.
# Idempotent; skips any harness that is not installed.

set -euo pipefail

export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"

if [ ! -x "$HOME/.local/bin/agy" ] && ! command -v agy >/dev/null 2>&1 && \
   [ ! -x "/opt/homebrew/bin/codex" ] && ! command -v codex >/dev/null 2>&1 && \
   [ ! -x "$HOME/.local/bin/claude" ] && ! command -v claude >/dev/null 2>&1; then
  exit 0
fi

DOTFILES_DIR="$(cd "$(dirname "$0")/.." && pwd -P)"
UPDATER="$DOTFILES_DIR/bin/update-agent-plugins"
LABEL="com.dotfiles.agent-plugin-updater"
OLD_LABEL="com.dotfiles.agy-plugin-updater"
PLIST_DIR="$HOME/Library/LaunchAgents"
PLIST="$PLIST_DIR/$LABEL.plist"
OLD_PLIST="$PLIST_DIR/$OLD_LABEL.plist"
LOG_DIR="$HOME/Library/Logs"
LOG_FILE="$LOG_DIR/agent-plugin-updater.log"

# Install or update immediately
"$UPDATER"

# Configure LaunchAgent on macOS to check every 6 hours
if [ "$(uname -s)" != "Darwin" ]; then
  exit 0
fi

mkdir -p "$PLIST_DIR" "$LOG_DIR"

UID_NUM="$(id -u)"

# Clean up superseded single-harness LaunchAgent if present
if [ -f "$OLD_PLIST" ] || launchctl print "gui/${UID_NUM}/${OLD_LABEL}" >/dev/null 2>&1; then
  launchctl bootout "gui/${UID_NUM}/${OLD_LABEL}" >/dev/null 2>&1 || true
  rm -f "$OLD_PLIST"
fi

TMP_PLIST="$(mktemp)"
cat > "$TMP_PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>${LABEL}</string>
  <key>ProgramArguments</key>
  <array>
    <string>${UPDATER}</string>
  </array>
  <key>StartInterval</key>
  <integer>21600</integer>
  <key>RunAtLoad</key>
  <false/>
  <key>Nice</key>
  <integer>15</integer>
  <key>EnvironmentVariables</key>
  <dict>
    <key>HOME</key>
    <string>${HOME}</string>
    <key>PATH</key>
    <string>${HOME}/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin</string>
  </dict>
  <key>StandardOutPath</key>
  <string>${LOG_FILE}</string>
  <key>StandardErrorPath</key>
  <string>${LOG_FILE}</string>
</dict>
</plist>
EOF

plist_changed=0
if [ ! -f "$PLIST" ] || ! cmp -s "$TMP_PLIST" "$PLIST"; then
  mv "$TMP_PLIST" "$PLIST"
  plist_changed=1
else
  rm -f "$TMP_PLIST"
fi

if [ "$plist_changed" -eq 1 ] || ! launchctl print "gui/${UID_NUM}/${LABEL}" >/dev/null 2>&1; then
  launchctl bootout "gui/${UID_NUM}/${LABEL}" >/dev/null 2>&1 || true
  launchctl bootstrap "gui/${UID_NUM}" "$PLIST"
fi
