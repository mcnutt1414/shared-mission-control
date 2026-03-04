#!/usr/bin/env bash
set -euo pipefail

# Mission Control — Installer
# Copies build script, symlinks skills, configures hooks

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MC_HOME="$HOME/.mission-control"
CLAUDE_DIR="$HOME/.claude"
SKILLS_DIR="$CLAUDE_DIR/skills"
SETTINGS="$CLAUDE_DIR/settings.json"

echo "Installing Mission Control..."

# 1. Copy build.sh to ~/.mission-control/
mkdir -p "$MC_HOME"
cp "$SCRIPT_DIR/build.sh" "$MC_HOME/build.sh"
chmod +x "$MC_HOME/build.sh"
echo "  Copied build.sh → $MC_HOME/build.sh"

# 2. Symlink skills into ~/.claude/skills/
mkdir -p "$SKILLS_DIR"

for skill in mc-bootstrap mc-update; do
  TARGET="$SKILLS_DIR/$skill"
  SOURCE="$SCRIPT_DIR/skills/$skill"

  if [ -L "$TARGET" ]; then
    rm "$TARGET"
  elif [ -d "$TARGET" ]; then
    echo "  Warning: $TARGET is a real directory, skipping (remove it manually to link)"
    continue
  fi

  ln -s "$SOURCE" "$TARGET"
  echo "  Linked skill: $skill → $TARGET"
done

# 3. Configure session-end hook in settings.json
mkdir -p "$CLAUDE_DIR"

HOOK_CMD="bash $SCRIPT_DIR/hooks/mc-session-end.sh"

if [ -f "$SETTINGS" ]; then
  # Check if hook already configured
  if grep -q "mc-session-end" "$SETTINGS" 2>/dev/null; then
    echo "  Hook already configured in settings.json"
  else
    # Add hook to existing settings using a temp file approach
    # We need to add to or create the hooks.PostToolUse array
    # Use python3 (available on macOS) for safe JSON manipulation
    python3 -c "
import json, sys

with open('$SETTINGS', 'r') as f:
    settings = json.load(f)

hooks = settings.setdefault('hooks', {})
stop_hooks = hooks.setdefault('Stop', [])

hook_entry = {
    'matcher': '',
    'hooks': [{
        'type': 'command',
        'command': '$HOOK_CMD'
    }]
}

stop_hooks.append(hook_entry)

with open('$SETTINGS', 'w') as f:
    json.dump(settings, f, indent=2)
    f.write('\n')
" 2>/dev/null && echo "  Added session-end hook to settings.json" || echo "  Could not auto-configure hook (add manually — see README)"
  fi
else
  # Create new settings with hook
  cat > "$SETTINGS" << JSONEOF
{
  "hooks": {
    "Stop": [
      {
        "matcher": "",
        "hooks": [
          {
            "type": "command",
            "command": "$HOOK_CMD"
          }
        ]
      }
    ]
  }
}
JSONEOF
  echo "  Created settings.json with session-end hook"
fi

# 4. Set MISSION_CONTROL_HOME env hint
echo ""
echo "Mission Control installed!"
echo ""
echo "Available skills:"
echo "  /mc-bootstrap  — Initialize mission control in any project"
echo "  /mc-update     — Sync board with recent project activity"
echo ""
echo "Optional: Add to your shell profile for explicit path resolution:"
echo "  export MISSION_CONTROL_HOME=\"$MC_HOME\""
echo ""
echo "Get started: cd into a project and run /mc-bootstrap"
