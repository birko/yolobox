---
id: TASK-011
parent: EPIC-003
feature: FEATURE-003
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P2
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-02
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: [TASK-010]
blocks: []
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: []
pr: 18
github-issue: null
jira-key: null
---

# Add a .dockerignore

## Context

FEATURE-003 D2 (part). There is no `.dockerignore`, so the whole repo including `.git`, `tasks/`, `docs/` and any local `.env*` and `helperrepos/` is sent as build context. Add one that excludes them while keeping everything the Dockerfile copies (`home/yolo/`, `entrypoint.sh`). Saves build time; image size should be unchanged — record both in `docs/image-size.md`.

Upstream-neutral: offer back to krivulcik/yolobox (cherry-pick onto `upstream/master`).

## Acceptance criteria

- [x] `.dockerignore` excludes `.git`, `.env`, `.env.*`, `helperrepos/`, `docs/`, `tasks/`, `tests/`, `.github/`
- [x] Image builds and contains the same files as before
- [x] Build-context size before/after recorded in `docs/image-size.md`

## Out of scope

- Other size changes

## Human test plan

N/A — fully covered by `tests/image-size.bats` (the build context leaves out `.git`, local settings and the lifecycle folders), added by TASK-024 after the FEATURE-003 review found the earlier claim, "the CI build", checked nothing

## Outcome

`.dockerignore` excludes `.git`, `.github/`, `.claude/`, `.env`, `.env.*`, `helperrepos/`, `docs/`, `tasks/` and `tests/`. Build context 2.60 MB / 545 files → 0.41 MB / 58 files (measured by copying the whole context into a throwaway image); local `.env` and `.env.wsl`, which may hold keys, no longer reach the build. A build without the file and one with it produce identical layers (29 of 29), so the image has the same files. Recorded in `docs/image-size.md`. Full suite not re-run: no image content changed; CI builds and tests it.
Security: removes local settings files from the build context; nothing added.

## Implementation plan

_Drafted 2026-12-05 at pick._

1. Measure the build context before: a throwaway build (`FROM busybox`, `COPY . /ctx`, `du`) over the repo as it is on disk, local `.env*` and `helperrepos/` included.
2. `.dockerignore`: `.git`, `.github/`, `.env`, `.env.*`, `helperrepos/`, `docs/`, `tasks/`, `tests/`, plus `.claude/`. Everything the Dockerfile copies (`home/yolo/`, `skills/`, `entrypoint.sh`) stays.
3. Measure again; rebuild `yoloimage` and check the image ID is unchanged (every `COPY` layer a cache hit means the same files went in).
4. Record both in `docs/image-size.md`; changelog line in README.
