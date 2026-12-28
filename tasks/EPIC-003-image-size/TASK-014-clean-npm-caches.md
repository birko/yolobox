---
id: TASK-014
parent: EPIC-003
feature: FEATURE-003
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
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
pr: 2
github-issue: null
jira-key: null
---

# Clean npm caches in the layers that fill them

## Context

FEATURE-003 D2 (part). The global pi install and the extension installs leave npm's cache (`~/.npm`, `/root/.npm`) in their layers. Clean it in the same RUN step (`npm cache clean --force`). No behaviour change. Record the saving. TASK-010 measured these caches at 218 MB (`/home/yolo/.npm` 121 MB, `/root/.npm` 97 MB), the largest saving in FEATURE-003 that changes nothing the box does; raised to P1 on 2026-12-02 for that reason.

Upstream-neutral: offer back.

## Acceptance criteria

- [x] No npm cache directory remains in any layer of the final image
- [x] Size before/after recorded

## Out of scope

- Changing what gets installed

## Human test plan

N/A — fully covered by `tests/image-size.bats` (no npm download cache in the image), added by TASK-024 after the FEATURE-003 review found the earlier claim, "the CI build", checked nothing

## Outcome

`Dockerfile`: `npm cache clean --force` added in the same RUN as the global pi install, the `anthropic-no-timeout` install and the pi-searxng build.
Default image 3.15 GB → 2.84 GB (`docker image inspect`); per layer: pi 277 → 180 MB, anthropic-no-timeout 15 → 11.2 MB, pi-searxng 355 → 229 MB, 227 MB together.
Verified on a local build: `/root/.npm` and `/home/yolo/.npm` hold only ~180 KB of npm logs, `pi --version` runs (1.7.0), pi-searxng's `dist/index.js` and the extension's `node_modules` are present; the `INSTALL_PI=false` build is unchanged (2,354,459,026 B vs 2,354,458,755 B).
Recorded in `docs/image-size.md` § Change log and the README changelog.

## Implementation plan

_Drafted 2026-12-02 at pick (plan default; no grill — three one-line edits)._

1. `Dockerfile`, global pi install (root): append `npm cache clean --force` in the same RUN → clears `/root/.npm`.
2. `Dockerfile`, `anthropic-no-timeout` `npm install --omit=dev` (root): same → clears what it adds to `/root/.npm`.
3. `Dockerfile`, pi-searxng (as the user, inside `su -c`): append `&& npm cache clean --force` → clears `/home/yolo/.npm`.
4. Build with defaults; check no `.npm` cache dir remains (`du` of `/root/.npm`, `/home/yolo/.npm`); compare size with the baseline; also build `INSTALL_PI=false` to confirm the skip path still builds.
5. Append the row to `docs/image-size.md` § Change log; README `## Changelog` entry.
