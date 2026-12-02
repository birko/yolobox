---
id: TASK-014
parent: EPIC-003
feature: FEATURE-003
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: todo
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P1
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-02
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: [TASK-010]
blocks: []
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: []
pr: null
github-issue: null
jira-key: null
---

# Clean npm caches in the layers that fill them

## Context

FEATURE-003 D2 (part). The global pi install and the extension installs leave npm's cache (`~/.npm`, `/root/.npm`) in their layers. Clean it in the same RUN step (`npm cache clean --force`). No behaviour change. Record the saving. TASK-010 measured these caches at 218 MB (`/home/yolo/.npm` 121 MB, `/root/.npm` 97 MB), the largest saving in FEATURE-003 that changes nothing the box does; raised to P1 on 2026-12-02 for that reason.

Upstream-neutral: offer back.

## Acceptance criteria

- [ ] No npm cache directory remains in any layer of the final image
- [ ] Size before/after recorded

## Out of scope

- Changing what gets installed

## Human test plan

N/A — fully covered by the CI build and the recorded size

## Implementation plan

_Populated by `/tasks plan TASK-014` — leave empty until then._
