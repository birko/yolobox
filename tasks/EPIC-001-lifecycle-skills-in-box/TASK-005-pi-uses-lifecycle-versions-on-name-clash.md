---
id: TASK-005
parent: EPIC-001
feature: FEATURE-001
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: todo
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P1
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-02
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: [TASK-004]
blocks: []
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: []
pr: null
github-issue: null
jira-key: null
---

# pi uses lifecycle versions of clashing skills

## Context

FEATURE-001 D4. The image ships pi skills named `grill-me`, `tdd` and `code-review` in `~/.pi/agent/skills/` (from `home/yolo/.pi/agent/skills/`). `pi-install.sh` skips any name that already exists as a real directory, so today the shipped versions would win.

When `LIFECYCLE_SKILLS=true`, before `pi-install.sh` runs, `lifecycle-skills-update` moves every shipped skill whose name the lifecycle repo also provides into `~/.pi/agent/skills-disabled/` (set aside, not deleted), so the installer can link the lifecycle version. Computed from the repo's folder names, not a hard-coded list. Idempotent: a second run finds links, not directories, and moves nothing. With the option off nothing is moved.

Note: `~/.pi` is persisted, and TASK-001 (image updates to `~/.pi` never reach an existing workspace) changes how shipped content arrives there; whichever lands second must keep both behaviours.

Docs rule (AGENTS.md): README incl. a dated `## Changelog` entry; any new variable or build argument also in `.env.example` and `.env.wsl.example`, and passed by `docker-compose.yml` and `yolobox-wslc.ps1`.

## Acceptance criteria

- [ ] With the option on, `~/.pi/agent/skills/grill-me`, `tdd`, `code-review` are links into the lifecycle repo, and the shipped versions sit in `~/.pi/agent/skills-disabled/`
- [ ] Shipped skills with no lifecycle namesake are untouched
- [ ] Re-running `lifecycle-skills-update` moves nothing and prints no warning about these names
- [ ] With the option off, the shipped versions stay in place

## Out of scope

- Claude Code side (the image ships no Claude skills)

## Human test plan

- [ ] Box with `LIFECYCLE_SKILLS=true` → in pi, `/skill grill-me` (or the skills list) shows the lifecycle version; `ls ~/.pi/agent/skills-disabled` lists the three shipped ones
- [ ] Turn the option off and recreate → note what pi shows (expected: links remain until removed by hand; documented in README)

## Implementation plan

_Populated by `/tasks plan TASK-005` — leave empty until then._
