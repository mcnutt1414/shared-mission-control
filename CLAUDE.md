# Mission Control

Lightweight per-project Kanban dashboard. Single markdown file → static HTML board.

## Repo Structure

This is the **tool repo** — it holds the build script, templates, skills, and hooks. Each project gets its own `.mission-control/` directory when bootstrapped.

- `build.sh` — Reads `board.md`, generates `dashboard.html` (bash/awk/sed only)
- `templates/board.md` — Template for new project boards
- `skills/mc-bootstrap/` — Skill to initialize mission control in a project
- `skills/mc-update/` — Skill to sync board with recent activity
- `hooks/mc-session-end.sh` — Auto-captures session activity to board
- `install.sh` — Symlinks skills + configures hooks

## Board Format

```markdown
# Project Name
updated: YYYY-MM-DD

## Backlog
- [ ] task description @tag

## To Do
- [ ] task description @tag

## In Progress
- [ ] task description @tag

## Done
- [x] completed task @tag
```

### Rules

- `# Title` → page title and header
- `updated:` → last sync date (used by mc-update and hooks to scan since)
- `## Section` → Kanban column (Backlog, To Do, In Progress, Done)
- `- [ ] text @tag` → open task
- `- [x] text @tag` → completed task
- Multiple tags allowed: `- [ ] task @dev @ops`

### Tags

| Tag | Meaning | Dashboard Color |
|-----|---------|----------------|
| `@dev` | Code, features, bugs | Blue |
| `@sales` | Marketing, outreach, demos | Green |
| `@ops` | CI/CD, infra, deployment | Orange |
| `@recurring` | Regular maintenance | Purple |
| `@idea` | Speculative, nice-to-have | Gray |

## Usage

### Bootstrap a project
```
/mc-bootstrap
```
Creates `.mission-control/` with populated `board.md` and `dashboard.html`.

### Update the board
```
/mc-update
```
Scans for changes since last update, presents them for confirmation, rebuilds dashboard.

### Manual edit
Edit `.mission-control/board.md` directly, then:
```bash
bash .mission-control/build.sh
```

### Build script
```bash
# Default: reads board.md in same directory, outputs dashboard.html
bash build.sh

# Custom paths
bash build.sh /path/to/board.md /path/to/output.html
```

## Conventions

- No runtime dependencies — bash, awk, sed only
- Dashboard is a single self-contained HTML file (inline CSS + JS)
- Hooks are best-effort — never block or break anything
- One board.md per project — no file sprawl
