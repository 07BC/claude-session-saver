# session-saver

Automatically saves Claude Code session transcripts as markdown files on every 10 tool calls and on session exit.

## What it does

- **Every 10 tool calls** — saves a periodic snapshot (e.g. `session-abc12345-2026-04-26-t10.md`)
- **On session exit** — saves a final copy (e.g. `session-abc12345-2026-04-26.md`)
- **Default output** → `~/claude-sessions/`

Files are formatted markdown with YAML frontmatter (`session_id`, `saved_at`, `save_type`).

## Requirements

- macOS 14+
- Xcode Command Line Tools (`xcode-select --install`)
- Claude Code

## Install

```zsh
chmod +x install.sh
./install.sh
```

The install script:
1. Compiles `Sources/session-saver.swift` → `~/.claude/hooks/session-saver`
2. Merges `PostToolUse` and `Stop` hooks into `~/.claude/settings.json`

## Configuration

### Output directory

Set `CLAUDE_SESSION_SAVER_OUTPUT` in your shell profile before installing:

```zsh
export CLAUDE_SESSION_SAVER_OUTPUT="$HOME/my-notes/claude-sessions"
./install.sh
```

The env var is read at runtime, so you can change it without recompiling.

### Frequency

Edit `toolCallThreshold` at the top of `Sources/session-saver.swift`, then re-run `./install.sh`.

## File naming

| Save type | Filename pattern |
|---|---|
| Periodic | `session-{id8}-{date}-t{count}.md` |
| Final | `session-{id8}-{date}.md` |

## Obsidian users

If you use Obsidian, point `CLAUDE_SESSION_SAVER_OUTPUT` at a folder inside your vault:

```zsh
export CLAUDE_SESSION_SAVER_OUTPUT="$HOME/obsidian/AI/sessions"
```

To also install the session knowledge-extraction skill:

```zsh
./install.sh --with-skill
```

The skill reads saved session files and extracts durable learnings into your knowledge base.

## Uninstall

Remove the `session-saver` entries from `~/.claude/settings.json` and delete `~/.claude/hooks/session-saver`.
