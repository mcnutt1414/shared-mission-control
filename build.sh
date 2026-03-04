#!/usr/bin/env bash
set -euo pipefail

# Mission Control — Static Kanban Dashboard Builder
# Reads board.md, generates dashboard.html
# Zero dependencies beyond bash/awk/sed

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BOARD="${1:-$SCRIPT_DIR/board.md}"
OUTPUT="${2:-$(dirname "$BOARD")/dashboard.html}"

if [ ! -f "$BOARD" ]; then
  echo "Error: board.md not found at $BOARD" >&2
  exit 1
fi

# --- Parse board.md ---

# Extract title (first # line)
TITLE=$(awk '/^# /{print substr($0,3); exit}' "$BOARD")

# Extract updated date
UPDATED=$(awk '/^updated:/{print substr($0,10); exit}' "$BOARD")

# Parse columns and tasks with awk
# Output format: COLUMN_START|column_name or TASK|column|checked|text|tags
PARSED=$(awk '
/^## / {
  col = substr($0, 4)
  print "COLUMN_START|" col
  next
}
/^- \[[ xX]\] / {
  line = $0
  # Check if done
  checked = 0
  if (match(line, /^- \[[xX]\]/)) checked = 1

  # Extract text after checkbox
  sub(/^- \[[ xX]\] /, "", line)

  # Extract tags
  tags = ""
  tmp = line
  while (match(tmp, /@[a-zA-Z0-9_-]+/)) {
    tag = substr(tmp, RSTART+1, RLENGTH-1)
    if (tags != "") tags = tags ","
    tags = tags tag
    tmp = substr(tmp, RSTART + RLENGTH)
  }

  # Remove tags from display text
  text = line
  gsub(/ *@[a-zA-Z0-9_-]+/, "", text)
  # Trim trailing whitespace
  gsub(/[ \t]+$/, "", text)

  print "TASK|" col "|" checked "|" text "|" tags
}
' "$BOARD")

# --- Build HTML ---

# Function to get tag color class
tag_color() {
  case "$1" in
    dev)       echo "tag-dev" ;;
    sales)     echo "tag-sales" ;;
    ops)       echo "tag-ops" ;;
    recurring) echo "tag-recurring" ;;
    idea)      echo "tag-idea" ;;
    *)         echo "tag-other" ;;
  esac
}

# Collect all unique tags for filter buttons
ALL_TAGS=$(echo "$PARSED" | awk -F'|' '/^TASK/ && $5 != "" {
  split($5, t, ",")
  for (i in t) print t[i]
}' | sort -u)

# Collect column names in order
COLUMNS=$(echo "$PARSED" | awk -F'|' '/^COLUMN_START/{print $2}')

# Build filter buttons HTML
FILTER_HTML='<button class="filter-btn active" data-tag="all">All</button>'
while IFS= read -r tag; do
  [ -z "$tag" ] && continue
  FILTER_HTML="$FILTER_HTML"'<button class="filter-btn" data-tag="'"$tag"'">'"$tag"'</button>'
done <<< "$ALL_TAGS"

# Build columns HTML
COLUMNS_HTML=""
while IFS= read -r col; do
  [ -z "$col" ] && continue

  # Count tasks in this column
  TOTAL=$(echo "$PARSED" | awk -F'|' -v c="$col" '/^TASK/ && $2 == c' | wc -l | tr -d ' ')

  # Build task cards
  CARDS=""
  while IFS='|' read -r type tcol checked text tags; do
    [ "$type" != "TASK" ] && continue
    [ "$tcol" != "$col" ] && continue

    # Build tag badges
    TAG_HTML=""
    if [ -n "$tags" ]; then
      IFS=',' read -ra TAG_ARR <<< "$tags"
      for t in "${TAG_ARR[@]}"; do
        CLASS=$(tag_color "$t")
        TAG_HTML="$TAG_HTML<span class=\"tag $CLASS\">$t</span>"
      done
    fi

    # Data attribute for filtering
    DATA_TAGS=""
    [ -n "$tags" ] && DATA_TAGS="$tags"

    # Card class
    CARD_CLASS="card"
    [ "$checked" = "1" ] && CARD_CLASS="card done"

    # Escape HTML in text
    SAFE_TEXT=$(echo "$text" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g; s/"/\&quot;/g')

    CARDS="$CARDS"'<div class="'"$CARD_CLASS"'" data-tags="'"$DATA_TAGS"'">'
    if [ "$checked" = "1" ]; then
      CARDS="$CARDS"'<span class="checkbox checked">&#9745;</span> '
    else
      CARDS="$CARDS"'<span class="checkbox">&#9744;</span> '
    fi
    CARDS="$CARDS"'<span class="card-text">'"$SAFE_TEXT"'</span>'
    [ -n "$TAG_HTML" ] && CARDS="$CARDS"'<div class="card-tags">'"$TAG_HTML"'</div>'
    CARDS="$CARDS"'</div>'
  done <<< "$PARSED"

  # Escape column name for HTML
  SAFE_COL=$(echo "$col" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g')

  COLUMNS_HTML="$COLUMNS_HTML"'<div class="column"><div class="column-header"><h2>'"$SAFE_COL"'</h2><span class="count">'"$TOTAL"'</span></div><div class="cards">'"$CARDS"'</div></div>'
done <<< "$COLUMNS"

# --- Write HTML file ---
cat > "$OUTPUT" << 'HTMLEOF'
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>TITLE_PLACEHOLDER</title>
<style>
  * { margin: 0; padding: 0; box-sizing: border-box; }
  body {
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
    background: #f0f2f5;
    color: #1a1a2e;
    min-height: 100vh;
  }
  header {
    background: #1a1a2e;
    color: #fff;
    padding: 1.25rem 2rem;
    display: flex;
    align-items: center;
    justify-content: space-between;
    flex-wrap: wrap;
    gap: 0.75rem;
  }
  header h1 { font-size: 1.4rem; font-weight: 600; }
  .updated { font-size: 0.8rem; opacity: 0.6; }
  .filters {
    display: flex;
    gap: 0.5rem;
    padding: 1rem 2rem;
    flex-wrap: wrap;
    background: #fff;
    border-bottom: 1px solid #e0e0e0;
  }
  .filter-btn {
    padding: 0.35rem 0.85rem;
    border: 1px solid #d0d0d0;
    border-radius: 100px;
    background: #fff;
    cursor: pointer;
    font-size: 0.8rem;
    font-weight: 500;
    transition: all 0.15s ease;
    color: #555;
  }
  .filter-btn:hover { border-color: #888; color: #1a1a2e; }
  .filter-btn.active {
    background: #1a1a2e;
    color: #fff;
    border-color: #1a1a2e;
  }
  .board {
    display: flex;
    gap: 1rem;
    padding: 1.25rem 2rem;
    overflow-x: auto;
    min-height: calc(100vh - 130px);
    align-items: flex-start;
  }
  .column {
    background: #e8eaed;
    border-radius: 10px;
    min-width: 280px;
    max-width: 340px;
    flex: 1;
    display: flex;
    flex-direction: column;
  }
  .column-header {
    padding: 0.85rem 1rem;
    display: flex;
    align-items: center;
    justify-content: space-between;
  }
  .column-header h2 {
    font-size: 0.85rem;
    font-weight: 700;
    text-transform: uppercase;
    letter-spacing: 0.04em;
    color: #555;
  }
  .count {
    background: #ccc;
    color: #555;
    font-size: 0.7rem;
    font-weight: 700;
    padding: 0.15rem 0.55rem;
    border-radius: 100px;
  }
  .cards { padding: 0 0.5rem 0.75rem; display: flex; flex-direction: column; gap: 0.5rem; }
  .card {
    background: #fff;
    border-radius: 8px;
    padding: 0.75rem;
    box-shadow: 0 1px 2px rgba(0,0,0,0.08);
    transition: box-shadow 0.15s ease;
    line-height: 1.45;
    font-size: 0.875rem;
  }
  .card:hover { box-shadow: 0 2px 8px rgba(0,0,0,0.12); }
  .card.done { opacity: 0.55; }
  .card.done .card-text { text-decoration: line-through; }
  .card.hidden { display: none; }
  .checkbox { margin-right: 0.25rem; font-size: 0.95rem; }
  .card-tags { margin-top: 0.45rem; display: flex; gap: 0.35rem; flex-wrap: wrap; }
  .tag {
    font-size: 0.65rem;
    font-weight: 600;
    padding: 0.15rem 0.5rem;
    border-radius: 100px;
    text-transform: uppercase;
    letter-spacing: 0.03em;
  }
  .tag-dev       { background: #dbeafe; color: #1d4ed8; }
  .tag-sales     { background: #dcfce7; color: #16a34a; }
  .tag-ops       { background: #ffedd5; color: #c2410c; }
  .tag-recurring { background: #ede9fe; color: #7c3aed; }
  .tag-idea      { background: #f1f5f9; color: #64748b; }
  .tag-other     { background: #f1f5f9; color: #64748b; }

  @media (max-width: 768px) {
    .board { flex-direction: column; padding: 1rem; }
    .column { min-width: 100%; max-width: 100%; }
    header { padding: 1rem; }
    .filters { padding: 0.75rem 1rem; }
  }
</style>
</head>
<body>
<header>
  <h1>TITLE_PLACEHOLDER</h1>
  <span class="updated">Updated: UPDATED_PLACEHOLDER</span>
</header>
<div class="filters">
  FILTERS_PLACEHOLDER
</div>
<div class="board">
  COLUMNS_PLACEHOLDER
</div>
<script>
document.querySelectorAll('.filter-btn').forEach(function(btn) {
  btn.addEventListener('click', function() {
    var tag = this.dataset.tag;
    document.querySelectorAll('.filter-btn').forEach(function(b) { b.classList.remove('active'); });
    this.classList.add('active');
    document.querySelectorAll('.card').forEach(function(card) {
      if (tag === 'all') {
        card.classList.remove('hidden');
      } else {
        var tags = (card.dataset.tags || '').split(',');
        card.classList.toggle('hidden', tags.indexOf(tag) === -1);
      }
    });
    // Update counts
    document.querySelectorAll('.column').forEach(function(col) {
      var visible = col.querySelectorAll('.card:not(.hidden)').length;
      col.querySelector('.count').textContent = visible;
    });
  });
});
</script>
</body>
</html>
HTMLEOF

# Replace placeholders
SAFE_TITLE=$(echo "$TITLE" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g; s/"/\&quot;/g')
sed -i '' "s|TITLE_PLACEHOLDER|$SAFE_TITLE|g" "$OUTPUT"
sed -i '' "s|UPDATED_PLACEHOLDER|$UPDATED|g" "$OUTPUT"

# Use perl for multi-line replacements (available on macOS and Linux)
perl -i -pe "
  BEGIN { \$f = q{$FILTER_HTML}; \$c = q{$COLUMNS_HTML}; }
  s|FILTERS_PLACEHOLDER|\$f|g;
  s|COLUMNS_PLACEHOLDER|\$c|g;
" "$OUTPUT"

echo "Dashboard generated: $OUTPUT"
