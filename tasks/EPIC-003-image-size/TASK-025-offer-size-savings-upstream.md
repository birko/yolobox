---
id: TASK-025
parent: EPIC-003
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: todo
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P3
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-28
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: []
blocks: []
findings: []
pr: null
github-issue: null
jira-key: null
---

# Offer the image size savings to krivulcik/yolobox

## Context

Filed at the FEATURE-003 sign-off, 2026-12-28. EPIC-003's success criteria include offering the upstream-neutral
savings back to `krivulcik/yolobox`, and nothing tracked it. FEATURE-003's decisions split the work in two:

- **Neutral, offer directly** (D2): `.dockerignore` (TASK-011), `npm cache clean --force` in the npm steps (TASK-014),
  `npm prune --omit=dev --omit=peer` for pi-searxng (TASK-013).
- **Changes what the box contains, ask the maintainer first** (D4, and the two options): apt without recommends with
  `python3` and the small tools named (TASK-016), `INSTALL_DOTNET` (TASK-015), `INSTALL_EXTRAS` (TASK-017).

Per AGENTS.md § *Keep the fork upstreamable*: a branch cut from `upstream/master` that cherry-picks only the product
commits, with no lifecycle file.

## Acceptance criteria

- [ ] A PR to krivulcik/yolobox carries the neutral savings, on a branch cut from `upstream/master`, with no file from `AGENTS.md`, `CLAUDE.md`, `docs/`, `tasks/` or the CI workflow
- [ ] The maintainer is asked about the box-changing ones (an issue, or a note in the PR), and the answer is recorded here
- [ ] The parts that depend on features upstream does not have (e.g. pi-searxng, if absent there) are left out and named

## Out of scope

- Offering the box-changing savings before the maintainer agrees (a follow-up task once the answer is in)

## Human test plan

- [ ] The upstream PR's build passes, and the owner reads its diff for lifecycle files before sending it
