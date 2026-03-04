---
name: mc-bootstrap
description: Use when setting up mission control for a project, initializing a project dashboard, or when user says /mc-bootstrap - scans project for existing tasks and creates .mission-control/ with Kanban board
---

# Mission Control Bootstrap

Initialize a `.mission-control/` Kanban dashboard for the current project.

## Steps

### 1. Detect Project

```
PROJECT_DIR=$(pwd)
PROJECT_NAME=$(basename "$PROJECT_DIR")
```

Check if `.mission-control/` already exists. If it does, warn the user and ask if they want to reinitialize (this will overwrite `board.md`).

### 2. Create Directory

```bash
mkdir -p .mission-control
```

### 3. Copy Build Script

Copy `build.sh` from the tool repo. Try these locations in order:
1. `$MISSION_CONTROL_HOME/build.sh`
2. `~/.mission-control/build.sh`
3. If neither exists, tell the user to run `install.sh` from `shared-mission-control` first

```bash
cp "${MISSION_CONTROL_HOME:-$HOME/.mission-control}/build.sh" .mission-control/build.sh
chmod +x .mission-control/build.sh
```

### 4. Scan for Existing Tasks

Gather context from the project. **All scans are best-effort** — skip any that fail silently.

**Git history** (recent work → In Progress / Done):
```bash
git log --oneline -20 2>/dev/null
```

**Code TODOs** (→ Backlog):
```bash
grep -rn "TODO\|FIXME\|HACK" --include="*.ts" --include="*.js" --include="*.py" --include="*.rs" --include="*.go" --include="*.md" . 2>/dev/null | head -30
```

**Project docs** (→ Backlog / To Do):
- Read `CLAUDE.md` if it exists
- Read files in `docs/` if the directory exists
- Read `README.md` for project context

**GitHub issues** (→ To Do / In Progress):
```bash
gh issue list --limit 20 2>/dev/null
```

**Package scripts** (ops context):
```bash
cat package.json 2>/dev/null | grep -A 20 '"scripts"'
```

### 5. Generate board.md

Start from the template and populate with discovered tasks. Use your judgment to categorize:

- **Backlog**: Code TODOs, ideas from docs, low-priority issues
- **To Do**: Open GitHub issues, documented next steps
- **In Progress**: Work matching recent commits, assigned issues
- **Done**: Recently completed items from git log (last few meaningful commits)

Apply tags based on context:
- `@dev` — code changes, features, bugs
- `@sales` — marketing, outreach, demos
- `@ops` — CI/CD, infra, deployment, scripts
- `@recurring` — regular maintenance, updates
- `@idea` — speculative, research, nice-to-have

Format:
```markdown
# {PROJECT_NAME}
updated: {TODAY's DATE as YYYY-MM-DD}

## Backlog
- [ ] description @tag

## To Do
- [ ] description @tag

## In Progress
- [ ] description @tag

## Done
- [x] description @tag
```

Write to `.mission-control/board.md`.

### 6. Build Dashboard

```bash
bash .mission-control/build.sh
```

### 7. Update .gitignore

If `.gitignore` exists, check if `.mission-control/dashboard.html` is already ignored. If not, append:

```
# Mission Control (generated)
.mission-control/dashboard.html
```

If no `.gitignore` exists, create one with that content.

### 8. Report to User

Tell the user:
- Mission control initialized for **{PROJECT_NAME}**
- Show a summary of discovered tasks (count per column)
- Tell them to open `.mission-control/dashboard.html` in their browser
- Mention they can edit `.mission-control/board.md` directly and re-run `bash .mission-control/build.sh`
- Mention `/mc-update` to sync changes later
