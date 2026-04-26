# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this project is

A Claude Code hook that saves session transcripts to an Obsidian vault as markdown files. It is a single Swift script compiled to a binary — no package manager, no dependencies beyond Xcode command line tools.

## Build & install

```zsh
./install.sh
```

This compiles `Sources/session-saver.swift` → `~/.claude/hooks/session-saver` and merges hook entries into `~/.claude/settings.json`.

To recompile manually:

```zsh
swiftc Sources/session-saver.swift -o ~/.claude/hooks/session-saver -O
```

## Architecture

The entire program is `Sources/session-saver.swift` — a single-file Swift script with no external dependencies.

**Flow:**
1. Claude Code invokes the binary via hook, passing JSON on stdin
2. `HookInput` is decoded from stdin — contains `session_id`, `transcript_path`, `hook_event_name`
3. For `PostToolUse`: counts `"type":"tool_use"` markers in the transcript; saves only when `count % toolCallThreshold == 0`
4. For `Stop`: always saves a final copy
5. `formatTranscript` reads the transcript JSON, formats it into `**You** / **Claude**` blocks with YAML frontmatter
6. Output is written to `~/Developer/obsidian/AI/sessions/`

**File naming:**
- Periodic: `session-{id8}-{date}-t{count}.md`
- Final: `session-{id8}-{date}.md`

## Configuration

Three constants at the top of `Sources/session-saver.swift`:

```swift
let vaultPath = (ProcessInfo.processInfo.environment["HOME"] ?? "") + "/Developer/obsidian"
let transcriptFolder = "AI/sessions"
let toolCallThreshold = 10
```

After editing, re-run `./install.sh` to recompile and redeploy.

## Hook registration

`install.sh` merges two hook entries into `~/.claude/settings.json`:
- `PostToolUse` — periodic saves
- `Stop` — final save on session exit

The merge is idempotent — running install multiple times will not duplicate entries.
