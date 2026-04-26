#!/bin/zsh
# install.sh — builds session-saver and wires up Claude Code hooks

set -euo pipefail

SCRIPT_DIR="${0:A:h}"
INSTALL_DIR="$HOME/.claude/hooks"
BINARY_NAME="session-saver"
BINARY_PATH="$INSTALL_DIR/$BINARY_NAME"
SETTINGS_PATH="$HOME/.claude/settings.json"

echo "→ Building session-saver..."
mkdir -p "$INSTALL_DIR"

swiftc \
  "$SCRIPT_DIR/Sources/session-saver.swift" \
  -o "$BINARY_PATH" \
  -O

chmod +x "$BINARY_PATH"
echo "  Built → $BINARY_PATH"

# ── Merge hooks into settings.json ──────────────────────────────────────────

echo "→ Updating $SETTINGS_PATH..."

# Create settings file if it doesn't exist
if [[ ! -f "$SETTINGS_PATH" ]]; then
  echo '{}' > "$SETTINGS_PATH"
fi

# Use Python (always available on macOS) to safely merge JSON
python3 - "$SETTINGS_PATH" "$BINARY_PATH" <<'PYEOF'
import json, sys

settings_path = sys.argv[1]
binary_path = sys.argv[2]

with open(settings_path) as f:
    settings = json.load(f)

hook_entry = {
    "matcher": "",
    "hooks": [
        {
            "type": "command",
            "command": binary_path
        }
    ]
}

hooks = settings.setdefault("hooks", {})

# PostToolUse — periodic save every 10 tool calls
post = hooks.setdefault("PostToolUse", [])
already = any(
    any(h.get("command") == binary_path for h in e.get("hooks", []))
    for e in post
)
if not already:
    post.append(hook_entry)

# Stop — final save on session exit
stop = hooks.setdefault("Stop", [])
already = any(
    any(h.get("command") == binary_path for h in e.get("hooks", []))
    for e in stop
)
if not already:
    stop.append({"hooks": [{"type": "command", "command": binary_path}]})

with open(settings_path, "w") as f:
    json.dump(settings, f, indent=2)

print("  settings.json updated")
PYEOF

echo ""
echo "✓ Done."
echo ""
echo "  Sessions will be saved to:"
echo "  ~/Developer/obsidian/AI/sessions/"
echo ""
echo "  Triggers:"
echo "  • Every 10 tool calls (PostToolUse)"
echo "  • On session exit (Stop)"
echo ""
echo "  To uninstall, remove the hooks entries from:"
echo "  $SETTINGS_PATH"
