#!/usr/bin/env bash
#
# Configure portable AI coding harness defaults and background services:
# - Link ccstatusline settings (~/.config/ccstatusline/settings.json)
# - Seed Antigravity CLI defaults & local mcp-agent-mail config when absent
# - Install and auto-update Compound Engineering across installed harnesses
#   (Antigravity, Codex, Claude Code) via a 6-hour macOS LaunchAgent
# - Configure local mcp-agent-mail LaunchAgent on fresh macOS machines when `am` exists
#
# Idempotent; skips any harness or tool that is not installed.

set -euo pipefail

export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"

DOTFILES_DIR="$(cd "$(dirname "$0")/.." && pwd -P)"

# 1. Link ccstatusline config (used by Claude Code statusLine)
CCSTATUS_SRC="$DOTFILES_DIR/agents/ccstatusline.json"
CCSTATUS_DST="$HOME/.config/ccstatusline/settings.json"
mkdir -p "$(dirname "$CCSTATUS_DST")"
if [ -f "$CCSTATUS_DST" ] && [ ! -L "$CCSTATUS_DST" ] && ! cmp -s "$CCSTATUS_SRC" "$CCSTATUS_DST"; then
  mv "$CCSTATUS_DST" "${CCSTATUS_DST}.bak"
fi
ln -sfn "$CCSTATUS_SRC" "$CCSTATUS_DST"

# 2. Seed Antigravity CLI defaults on fresh machines (never overwrite existing local state)
if [ -x "$HOME/.local/bin/agy" ] || command -v agy >/dev/null 2>&1; then
  AGY_SETTINGS_DST="$HOME/.gemini/antigravity-cli/settings.json"
  if [ ! -e "$AGY_SETTINGS_DST" ]; then
    mkdir -p "$(dirname "$AGY_SETTINGS_DST")"
    cp "$DOTFILES_DIR/agents/agy-settings.defaults.json" "$AGY_SETTINGS_DST"
    chmod 600 "$AGY_SETTINGS_DST"
  fi

  AGY_MCP_DST="$HOME/.gemini/config/mcp_config.json"
  if [ ! -e "$AGY_MCP_DST" ]; then
    mkdir -p "$(dirname "$AGY_MCP_DST")"
    cp "$DOTFILES_DIR/agents/agy-mcp.defaults.json" "$AGY_MCP_DST"
  fi
fi

# 3. Sync declared public plugin & skill registries (pointers only, no skill files)
REGISTRY="$DOTFILES_DIR/agents/plugins.json"

# 3a. Claude Code public marketplaces & plugins (only install missing entries)
CLAUDE_BIN=""
if [ -x "$HOME/.local/bin/claude" ]; then
  CLAUDE_BIN="$HOME/.local/bin/claude"
elif command -v claude >/dev/null 2>&1; then
  CLAUDE_BIN="$(command -v claude)"
fi

if [ -n "$CLAUDE_BIN" ] && [ -f "$REGISTRY" ] && command -v jq >/dev/null 2>&1; then
  CLAUDE_MP_FILE="$HOME/.claude/plugins/known_marketplaces.json"
  CLAUDE_INSTALLED_FILE="$HOME/.claude/plugins/installed_plugins.json"

  jq -r '.claude.marketplaces | to_entries[] | "\(.key)\t\(.value)"' "$REGISTRY" | while IFS=$'\t' read -r mp_name mp_repo; do
    if [ ! -f "$CLAUDE_MP_FILE" ] || ! jq -e --arg k "$mp_name" 'has($k)' "$CLAUDE_MP_FILE" >/dev/null 2>&1; then
      "$CLAUDE_BIN" plugin marketplace add "$mp_repo" || true
    fi
  done

  jq -r '.claude.plugins[]' "$REGISTRY" | while IFS= read -r plugin_id; do
    if [ ! -f "$CLAUDE_INSTALLED_FILE" ] || ! jq -e --arg k "$plugin_id" '.plugins | has($k)' "$CLAUDE_INSTALLED_FILE" >/dev/null 2>&1; then
      "$CLAUDE_BIN" plugin install "$plugin_id" || true
    fi
  done
fi

# 3b. Codex public marketplaces (only add missing entries)
CODEX_BIN=""
if [ -x "/opt/homebrew/bin/codex" ]; then
  CODEX_BIN="/opt/homebrew/bin/codex"
elif command -v codex >/dev/null 2>&1; then
  CODEX_BIN="$(command -v codex)"
fi

if [ -n "$CODEX_BIN" ] && [ -f "$REGISTRY" ] && command -v jq >/dev/null 2>&1; then
  jq -r '.codex.marketplaces | to_entries[] | "\(.key)\t\(.value)"' "$REGISTRY" | while IFS=$'\t' read -r mp_name mp_url; do
    if [ ! -d "$HOME/.codex/.tmp/marketplaces/$mp_name" ]; then
      "$CODEX_BIN" plugin marketplace add "$mp_url" || true
    fi
  done
fi

# 3c. Embedded CLI skills (e.g. basecamp)
if command -v basecamp >/dev/null 2>&1 && [ ! -d "$HOME/.agents/skills/basecamp" ]; then
  basecamp skill install || true
fi

# 4. Install/update Compound Engineering across installed harnesses + LaunchAgent
if [ -x "$HOME/.local/bin/agy" ] || command -v agy >/dev/null 2>&1 || \
   [ -x "/opt/homebrew/bin/codex" ] || command -v codex >/dev/null 2>&1 || \
   [ -x "$HOME/.local/bin/claude" ] || command -v claude >/dev/null 2>&1; then
  UPDATER="$DOTFILES_DIR/bin/update-agent-plugins"
  LABEL="com.dotfiles.agent-plugin-updater"
  OLD_LABEL="com.dotfiles.agy-plugin-updater"
  PLIST_DIR="$HOME/Library/LaunchAgents"
  PLIST="$PLIST_DIR/$LABEL.plist"
  OLD_PLIST="$PLIST_DIR/$OLD_LABEL.plist"
  LOG_DIR="$HOME/Library/Logs"
  LOG_FILE="$LOG_DIR/agent-plugin-updater.log"

  "$UPDATER"

  if [ "$(uname -s)" = "Darwin" ]; then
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
  fi
fi

# 5. Install mcp-agent-mail LaunchAgent on fresh macOS machines when `am` exists
if [ "$(uname -s)" = "Darwin" ]; then
  AM_BIN=""
  if [ -x "$HOME/.local/bin/am" ]; then
    AM_BIN="$HOME/.local/bin/am"
  elif command -v am >/dev/null 2>&1; then
    AM_BIN="$(command -v am)"
  fi

  AM_PLIST="$HOME/Library/LaunchAgents/com.agent-mail.plist"
  if [ -n "$AM_BIN" ] && [ ! -f "$AM_PLIST" ]; then
    AM_ROOT="$HOME/.local/share/mcp-agent-mail/git_mailbox_repo"
    AM_LOG_DIR="$HOME/Library/Logs/agent-mail"
    mkdir -p "$HOME/Library/LaunchAgents" "$AM_ROOT" "$AM_LOG_DIR"
    cat > "$AM_PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>com.agent-mail</string>
  <key>ProgramArguments</key>
  <array>
    <string>${AM_BIN}</string>
    <string>serve-http</string>
    <string>--host</string>
    <string>127.0.0.1</string>
    <string>--port</string>
    <string>8765</string>
    <string>--no-tui</string>
  </array>
  <key>WorkingDirectory</key>
  <string>${AM_ROOT}</string>
  <key>EnvironmentVariables</key>
  <dict>
    <key>DATABASE_URL</key>
    <string>sqlite://${AM_ROOT}/storage.sqlite3</string>
    <key>RUST_LOG</key>
    <string>info</string>
    <key>STORAGE_ROOT</key>
    <string>${AM_ROOT}</string>
    <key>WORKTREES_ENABLED</key>
    <string>1</string>
  </dict>
  <key>RunAtLoad</key>
  <true/>
  <key>KeepAlive</key>
  <dict>
    <key>SuccessfulExit</key>
    <false/>
  </dict>
  <key>ThrottleInterval</key>
  <integer>30</integer>
  <key>StandardOutPath</key>
  <string>${AM_LOG_DIR}/stdout.log</string>
  <key>StandardErrorPath</key>
  <string>${AM_LOG_DIR}/stderr.log</string>
</dict>
</plist>
EOF
    launchctl bootstrap "gui/$(id -u)" "$AM_PLIST" || true
  fi
fi
