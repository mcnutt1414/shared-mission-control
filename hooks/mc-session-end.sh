#!/usr/bin/env bash
# Mission Control — Session End Hook
# Best-effort: silently exits on any failure
# Appends session activity to board.md and rebuilds dashboard

set -euo pipefail

BOARD=".mission-control/board.md"
BUILD=".mission-control/build.sh"

# Exit silently if no mission control in this project
[ -f "$BOARD" ] || exit 0
[ -f "$BUILD" ] || exit 0

# Get the last updated date from board
UPDATED=$(awk '/^updated:/{print substr($0,10); exit}' "$BOARD" | xargs)
[ -z "$UPDATED" ] && exit 0

# Get new commits since last update
NEW_COMMITS=$(git log --oneline --since="$UPDATED" 2>/dev/null || true)
[ -z "$NEW_COMMITS" ] && exit 0

# Parse commits into task entries
# Look for patterns suggesting completion: "fix", "complete", "finish", "resolve", "close"
DONE_PATTERN="^[a-f0-9]+ (fix|complete|finish|resolve|close|done|implement|add)"
# Everything else goes to In Progress
IN_PROGRESS_ITEMS=""
DONE_ITEMS=""

while IFS= read -r line; do
  [ -z "$line" ] && continue
  # Strip commit hash
  DESC=$(echo "$line" | sed 's/^[a-f0-9]* //')
  # Skip merge commits and trivial commits
  echo "$DESC" | grep -qi "^merge\|^bump\|^chore.*version" && continue

  # Check if already on the board (fuzzy match on first 30 chars)
  SHORT=$(echo "$DESC" | cut -c1-30)
  grep -qi "$SHORT" "$BOARD" 2>/dev/null && continue

  if echo "$line" | grep -qiE "$DONE_PATTERN"; then
    DONE_ITEMS="$DONE_ITEMS
- [x] $DESC @dev"
  else
    IN_PROGRESS_ITEMS="$IN_PROGRESS_ITEMS
- [ ] $DESC @dev"
  fi
done <<< "$NEW_COMMITS"

# If nothing new to add, just update timestamp
CHANGED=0

if [ -n "$IN_PROGRESS_ITEMS" ]; then
  # Insert after "## In Progress" line
  ESCAPED=$(echo "$IN_PROGRESS_ITEMS" | sed 's/[&/\]/\\&/g')
  sed -i '' "/^## In Progress$/a\\
$IN_PROGRESS_ITEMS" "$BOARD" 2>/dev/null || true
  CHANGED=1
fi

if [ -n "$DONE_ITEMS" ]; then
  # Insert after "## Done" line
  sed -i '' "/^## Done$/a\\
$DONE_ITEMS" "$BOARD" 2>/dev/null || true
  CHANGED=1
fi

# Update timestamp
TODAY=$(date +%Y-%m-%d)
sed -i '' "s/^updated: .*/updated: $TODAY/" "$BOARD" 2>/dev/null || true

# Rebuild dashboard
bash "$BUILD" 2>/dev/null || true
