---
name: mc-update
description: Use when updating mission control board, syncing project status to dashboard, or when user says /mc-update - scans for changes since last update and refreshes the Kanban board
---

# Mission Control Update

Sync the project's `.mission-control/board.md` with recent activity and regenerate the dashboard.

## Steps

### 1. Read Current Board

```bash
cat .mission-control/board.md
```

If `.mission-control/board.md` doesn't exist, tell the user to run `/mc-bootstrap` first.

Parse the `updated:` date from the board. This is the baseline for scanning changes.

### 2. Scan for Changes Since Last Update

All scans are **best-effort** — skip any that fail.

**New commits since last update:**
```bash
git log --oneline --since="{UPDATED_DATE}" 2>/dev/null
```

**New or changed TODOs:**
```bash
grep -rn "TODO\|FIXME\|HACK" --include="*.ts" --include="*.js" --include="*.py" --include="*.rs" --include="*.go" --include="*.md" . 2>/dev/null | head -30
```
Compare against tasks already on the board to find new ones.

**GitHub issue changes:**
```bash
gh issue list --state all --limit 20 2>/dev/null
```
Look for newly opened, closed, or status-changed issues.

**Resolved items:**
- Check if any `- [ ]` tasks on the board correspond to completed work (closed issues, commits that reference fixing/completing something)
- Check if code TODOs that were on the board have been removed from the codebase

### 3. Present Changes to User

Show the user what was discovered:

- **New tasks to add** — list each with proposed column and tag
- **Tasks to move to Done** — items that appear completed
- **Tasks to remove** — TODOs that no longer exist in code

Ask the user to confirm or adjust before making changes. Example:

> **Discovered changes since {UPDATED_DATE}:**
>
> **New tasks:**
> - "Add rate limiting to API" @dev → To Do
> - "Update deployment docs" @ops → Backlog
>
> **Completed:**
> - "Fix login bug" — found matching commit, move to Done
>
> **Should I apply these updates?**

### 4. Update board.md

Apply confirmed changes:
- Add new tasks to appropriate columns
- Move completed tasks to Done (change `- [ ]` to `- [x]`)
- Remove tasks the user agreed to remove
- Update the `updated:` timestamp to today's date

Write the updated `.mission-control/board.md`.

### 5. Rebuild Dashboard

```bash
bash .mission-control/build.sh
```

### 6. Report

Tell the user:
- Summary of changes applied (X added, Y completed, Z removed)
- Board updated to {TODAY's DATE}
- Dashboard regenerated — refresh browser to see changes
