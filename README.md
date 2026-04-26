# session-saver

A Claude Code hook that automatically saves your session transcripts to an Obsidian vault as readable markdown files — so nothing you worked through with Claude gets lost when the window closes.

It hooks into two Claude Code lifecycle events: every 10 tool calls for a rolling snapshot, and once more on session exit for a clean final copy. Each file includes YAML frontmatter (`session_id`, `saved_at`, `save_type`) and formats the conversation into readable `**You** / **Claude**` blocks, with inline tool calls noted in place.

Written in Swift. Compiled to a single binary. No dependencies beyond Xcode command line tools.

---

## Requirements

- macOS 14+
- Xcode command line tools (`swiftc`)
- An Obsidian vault at `~/Developer/obsidian` (or edit the path in `Sources/session-saver.swift`)
- Claude Code

---

## Install

```zsh
chmod +x install.sh
./install.sh
```

The install script:
1. Compiles `Sources/session-saver.swift` → `~/.claude/hooks/session-saver`
2. Merges `PostToolUse` and `Stop` hook entries into `~/.claude/settings.json`

Sessions are saved to `~/Developer/obsidian/AI/sessions/`.

---

## How it works

| Event | Behaviour |
|---|---|
| `PostToolUse` | Saves a snapshot every 10 tool calls |
| `Stop` | Saves a final copy when the session ends |

### File naming

| Save type | Pattern |
|---|---|
| Periodic | `session-{id8}-{date}-t{count}.md` |
| Final | `session-{id8}-{date}.md` |

---

## Customisation

Open `Sources/session-saver.swift` and edit the top of the file:

```swift
let vaultPath = (ProcessInfo.processInfo.environment["HOME"] ?? "") + "/Developer/obsidian"
let transcriptFolder = "AI/sessions"
let toolCallThreshold = 10
```

After editing, re-run `./install.sh` to recompile and redeploy.

---

## Processing sessions later

Run the `learn` skill in Claude against any saved session file to extract architecture decisions, patterns, and notes into your knowledge base.

---

## Uninstall

Remove the `session-saver` entries from `~/.claude/settings.json` and delete `~/.claude/hooks/session-saver`.

---

## License

MIT — see [LICENSE](LICENSE).
