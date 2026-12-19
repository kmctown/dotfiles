# Documentation Updates

## 2026-04-04 — Initial documentation suite

Created full DocForge documentation suite:

- `AGENTS.md` — root router with rules, commands, and conventions
- `CLAUDE.md` — pointer to AGENTS.md
- `docs/INDEX.md` — central navigation
- `docs/reference/architecture.md` — system map, install flow, load order, tech stack
- `docs/reference/design-patterns-and-conventions.md` — naming, shell, install, symlink, error-handling patterns
- `docs/reference/lessons-learned.md` — oh-my-zsh overwrite, zellij key conflicts, zellij→cmux migration, Claude permission modes, DCG hook check
- `docs/modules/cmux.md` — cmux terminal config, workspaces, socket API
- `docs/modules/shell.md` — zsh load order, oh-my-zsh, aliases
- `docs/modules/ai-coding.md` — Claude Code, Codex, agent workflows
- `docs/modules/macos.md` — system defaults, fix scripts
- `docs/modules/git.md` — git config, aliases, credential helper

### Resolved during creation

- `cca` alias: was referenced in README but missing from committed files. Added to `agents/aliases.zsh`.

## 2026-04-06 — Migrate from cmux to tmux

Standardized on tmux as the terminal multiplexer for all AI coding workflows. Reasons: Claude Code agent teams work natively with tmux, tmux is universally available, and it's useful beyond just AI coding.

- `tmux/aliases.zsh` — new `ai-cli`, `claude-teams`, `ai-swarm` functions using tmux sessions
- `cmux/` — deprecated (aliases stubbed, install.sh is no-op, config preserved)
- `zellij/` — deprecation notice updated (zellij → tmux)
- `docs/modules/tmux.md` — new module doc replacing cmux.md
- Updated: AGENTS.md, INDEX.md, architecture.md, ai-coding.md, lessons-learned.md

## 2026-04-13 — Canonicalize NTM shell integration

Moved NTM shell integration out of `zsh/zshrc.symlink` into a dedicated `ntm/` topic so it follows the repo's topic-centric shell loading conventions.

- Added: `ntm/completion.zsh` with guarded init: `(( $+commands[ntm] )) && eval "$(ntm shell zsh)"`
- Updated: `zsh/zshrc.symlink` to remove the unguarded direct `ntm` eval
- Updated: `docs/modules/shell.md`, `docs/modules/ai-coding.md`, `docs/reference/architecture.md`

## 2026-04-14 — Add Codex launcher script

Added a `bin/c` shortcut that mirrors `bin/a` and launches Codex with approvals and sandboxing disabled.

- Added: `bin/c`
- Updated: `AGENTS.md`, `docs/modules/ai-coding.md`

## 2026-08-05 — Stop vim-airline from overwriting the tmux status bar

The powerline status bar kept reverting to a plain date/time + hostname bar. Root cause was `edkolev/tmuxline.vim`: vim-airline auto-loaded its tmuxline extension whenever `$TMUX` was set and ran `tmux source` with `set -g status-*` on every vim startup, rewriting the bar server-wide. `git config core.editor = vim` made this fire on nearly every commit.

- Updated: `vim/vimrc.symlink` — removed the `tmuxline.vim` plugin, added `g:airline#extensions#tmuxline#enabled = 0`
- Updated: `tmux/tmux.conf.symlink` — explicitly set every option tmuxline used to clobber so `PREFIX + r` fully restores the bar
- Updated: `docs/modules/tmux.md` (new Status Bar section), `docs/reference/lessons-learned.md`

## 2026-12-19 — Fix shell Tab autocompletion conflicts

Fixed five stacked issues that broke or degraded zsh Tab completion across machines:

- Updated `zsh/zshrc.symlink` — deduplicate `fpath`, load `*/fpath.zsh` and `~/.grok/completions/zsh` before `oh-my-zsh` runs `compinit`, guard the fallback `compinit -i` behind `(( $+functions[compdef] ))`, and remove the trailing `compinit -C` from the grok installer block that wiped `compdef` entries from `*/completion.zsh` (such as `ntm` and its aliases). Fixed hardcoded `/Users/istream/.bun/_bun` to use `$HOME`.
- Updated `oh-my-zsh/index.zsh` — guard `_zshz_zle_completion_widget` so the upstream `z` plugin's trailing-space `/~` early return applies only to `z` instead of swallowing Tab for all commands (`cp`, `ls`, `cat`, etc.).
- Updated `zsh/config.zsh` — removed `setopt complete_aliases` so aliases (`gs`, `gco`, `d`, `ll`, `z`, etc.) expand before completion lookup and inherit their target command's completions.
- Updated `docker/aliases.zsh` — removed bogus `$*` from `d` and `d-c` aliases so alias-expanded completion works cleanly.
- Updated `zsh/completion.zsh` — restored bidirectional case-insensitive, partial-word, and substring `matcher-list` plus `menu select` instead of overwriting Oh My Zsh's matcher with `'m:{a-z}={A-Z}'`.
- Updated: `docs/modules/shell.md`, `docs/reference/lessons-learned.md`

## 2026-12-19 — Auto-update Compound Engineering across all AI harnesses

Added a canonical dotfiles updater and macOS LaunchAgent so `compound-engineering` installs and stays on the latest upstream version across Antigravity, Codex, and Claude Code:

- Added `bin/update-agent-plugins` — checks upstream `HEAD` SHA once via `git ls-remote` (fast, offline-safe) and runs each installed harness's native plugin update command only when upstream changes
- Added `agents/install.sh` — runs `update-agent-plugins` and installs an idempotent per-user LaunchAgent (`com.dotfiles.agent-plugin-updater`, every 6 hours) logging to `~/Library/Logs/agent-plugin-updater.log`
- Updated: `docs/modules/ai-coding.md`

## 2026-12-19 — Close machine drift for fresh-Mac bootstrap

Reconciled portable daily tools, runtimes, and editor/harness defaults into dotfiles while keeping private/work-specific tooling and machine-local overrides out of the public repo:

- Updated `Brewfile` — added missing daily CLI tools (`jq`, `ripgrep`, `fzf`, `git-delta`, `rbenv`, `zstd`, `postgresql@18`, `libpq`, `vhs`, `ttyd`, `silicon`, `poppler`, `tesseract`, `render`, `azure-cli`), agent tools (`agent-browser`, `caam`, `franken-tts`), and daily GUI apps (`orbstack`, `cmux`, `slack`, `tailscale-app`, `granola`, `obsidian`, `figma`, `dbeaver-community`, `dropbox`, `google-chrome`, `claude`, `chatgpt`, `github`, `discord`)
- Added `zsh/zprofile.symlink` and `zsh/zshenv.symlink` (with untracked `~/.zshenv.local` hook for machine-specific overrides)
- Updated `git/gitconfig.symlink` (`rerere.enabled = true`) and added `git/install.sh` (`gh-stack` extension)
- Added `mise/` (`config.toml` + `install.sh`) and `zed/` (`settings.json` + `install.sh`), updated `cmux/install.sh` and `vscode/install.sh`
- Extended `agents/install.sh` with `ccstatusline` symlink, fresh-machine Antigravity defaults/MCP seeding, and `mcp-agent-mail` LaunchAgent; added `bin/ai-session-bounded-run` and `bin/ai-session-logrotate`
- Removed stale `functions/_brew` (shadowed Homebrew's `_brew`) and broken `git/completion.zsh`
- Updated `docs/modules/shell.md`, `docs/modules/cmux.md`, `docs/modules/ai-coding.md`

## 2026-12-19 — Add declarative public plugin and skill registry

Added `agents/plugins.json` as a manifest-only registry of public plugins and skill sources (no actual skill files or private repos stored in dotfiles), and wired `agents/install.sh` to idempotently install any missing public Claude/Codex marketplaces, Claude plugins, and embedded CLI skills on fresh machines.

- Added `agents/plugins.json`
- Updated `agents/install.sh`, `docs/modules/ai-coding.md`

## Maintenance & Accretion

Add a dated entry here whenever documentation is created, updated, or when a gap is identified. Each entry should describe what changed and why.
