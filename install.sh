#!/bin/zsh
# install.sh — builds session-saver and wires up Claude Code hooks
#
# Usage: ./install.sh [--with-skill]
#
# Options:
#   --with-skill   Also install the Obsidian session-saver skill
#
# Environment:
#   CLAUDE_SESSION_SAVER_OUTPUT   Override the output directory
#                                 (default: ~/claude-sessions/)

set -euo pipefail

SCRIPT_DIR="${0:A:h}"
INSTALL_DIR="$HOME/.claude/hooks"
BINARY_NAME="session-saver"
BINARY_PATH="$INSTALL_DIR/$BINARY_NAME"
SETTINGS_PATH="$HOME/.claude/settings.json"
WITH_SKILL=0

for arg in "$@"; do
  [[ "$arg" == "--with-skill" ]] && WITH_SKILL=1
done

echo "→ Building session-saver..."
mkdir -p "$INSTALL_DIR"

swiftc \
  "$SCRIPT_DIR/Sources/session-saver.swift" \
  -o "$BINARY_PATH" \
  -O

chmod +x "$BINARY_PATH"
echo "  Built → $BINARY_PATH"

# ── Optionally install skill ─────────────────────────────────────────────────

if [[ $WITH_SKILL -eq 1 ]]; then
  SKILL_DIR="$HOME/.claude/skills/session-saver"
  echo "→ Installing skill..."
  mkdir -p "$SKILL_DIR"
  cp "$SCRIPT_DIR/SKILL.md" "$SKILL_DIR/SKILL.md"
  echo "  Installed → $SKILL_DIR/SKILL.md"
fi

# ── Merge hooks into settings.json ──────────────────────────────────────────

echo "→ Updating $SETTINGS_PATH..."

if [[ ! -f "$SETTINGS_PATH" ]]; then
  echo '{}' > "$SETTINGS_PATH"
fi

python3 - "$SETTINGS_PATH" "$BINARY_PATH" <<'PYEOF'
import json, sys, os

settings_path = sys.argv[1]
binary_path = sys.argv[2]

def is_session_saver(entry):
    return any("session-saver" in h.get("command", "") for h in entry.get("hooks", []))

with open(settings_path) as f:
    settings = json.load(f)

hooks = settings.setdefault("hooks", {})

for event in ("PostToolUse", "Stop"):
    hooks[event] = [e for e in hooks.get(event, []) if not is_session_saver(e)]

hook_entry = {
    "matcher": "",
    "hooks": [{"type": "command", "command": binary_path}]
}

hooks["PostToolUse"].append(hook_entry)
hooks["Stop"].append({"hooks": [{"type": "command", "command": binary_path}]})

with open(settings_path, "w") as f:
    json.dump(settings, f, indent=2)

print("  settings.json updated")
PYEOF

OUTPUT_DIR="${CLAUDE_SESSION_SAVER_OUTPUT:-$HOME/claude-sessions}"

echo ""
echo "✓ Done."
echo ""
echo "  Sessions will be saved to:"
echo "  $OUTPUT_DIR"
echo ""
echo "  Triggers:"
echo "  • Every 10 tool calls (PostToolUse)"
echo "  • On session exit (Stop)"
echo ""
echo "  To change the output directory, set CLAUDE_SESSION_SAVER_OUTPUT"
echo "  in your shell profile and re-run ./install.sh"
echo ""
echo "  To uninstall, remove the hooks entries from:"
echo "  $SETTINGS_PATH"
