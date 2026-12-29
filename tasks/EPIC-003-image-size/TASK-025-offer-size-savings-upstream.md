---
id: TASK-025
parent: EPIC-003
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: in-progress
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P3
blocked: 'waiting on the maintainer: krivulcik/yolobox PR 11, and the question about the box-changing savings'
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

- [x] A PR to krivulcik/yolobox carries the neutral savings, on a branch cut from `upstream/master`, with no file from `AGENTS.md`, `CLAUDE.md`, `docs/`, `tasks/` or the CI workflow
- [ ] The maintainer is asked about the box-changing ones (an issue, or a note in the PR), and the answer is recorded here
- [x] The parts that depend on features upstream does not have (e.g. pi-searxng, if absent there) are left out and named

## Out of scope

- Offering the box-changing savings before the maintainer agrees (a follow-up task once the answer is in)

## Human test plan

- [ ] The upstream PR's build passes, and the owner reads its diff for lifecycle files before sending it

## Implementation plan

_Drafted 2026-12-28 at pick. The owner set the scope: image size only, nothing of the fork's other additions (lifecycle skills, browser preview)._

1. Branch `upstream/size-savings` from `upstream/master` in a temporary worktree. Upstream is 82 commits behind, so cherry-picks conflict: apply the three neutral changes by hand to upstream's Dockerfile — `npm cache clean --force` in the three npm steps (TASK-014), `npm prune --omit=dev --omit=peer` after the pi-searxng build (TASK-013), a `.dockerignore` fitted to upstream's tree (TASK-011) — plus one changelog entry.
2. Build upstream as-is and with the change; record both sizes and use them in the PR and changelog.
3. Show the owner the diff and the PR text; push to the fork and open the PR to krivulcik/yolobox only on their go-ahead, with a note asking the maintainer about the box-changing savings (D4, `INSTALL_DOTNET`, `INSTALL_EXTRAS`).

## Progress log

- 2026-12-28 — `upstream/size-savings` (one commit, cut from `upstream/master`, 3 files: `Dockerfile`, `.dockerignore`, `README.md`) pushed to the fork and offered as krivulcik/yolobox PR 11. Measured on upstream's Dockerfile: 3.02 GB → 2.47 GB (551 MB); no npm cache left, pi-searxng without TypeScript or the second pi, `web_fetch` and `internet_search` work (the fork's `pi-web-tools.bats` tests 1–2; test 3 looks in the fork's `/opt` path, so its check was run by hand at upstream's path and passed). Nothing needed leaving out: upstream has pi-searxng. The PR asks the maintainer about the box-changing savings (D4, `INSTALL_DOTNET`, `INSTALL_EXTRAS`). Upstream has no CI, so its build was this local one.
- 2026-12-29 — at the owner's request, PR 11 gained a second commit (96076b8): the `.dockerignore` also leaves out the local files `.gitignore` hides under `home/yolo/` (TASK-026's fix). Checked on the upstream branch with probe files at each path: none reached the build context. The PR description names it.
