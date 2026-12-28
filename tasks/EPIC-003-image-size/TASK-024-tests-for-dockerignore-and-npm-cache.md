---
id: TASK-024
parent: EPIC-003
feature: FEATURE-003
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P2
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

# Tests for the .dockerignore and the npm cache cleanup

## Context

Found at `/feature review FEATURE-003` (Gate B), 2026-12-28. TASK-011 (`.dockerignore`) and TASK-014 (`npm cache
clean --force` in the npm steps) marked their Human test plans `N/A`, naming the CI build as the coverage. The build
passes with or without either change, and no test checks them, so the `N/A` claims had no coverage behind them. The
owner chose to add the tests rather than check by hand.

## Acceptance criteria

- [x] A test builds from the repo's build context and finds no `.git`, `.env`/`.env.*`, `.claude/`, `helperrepos/`, `docs/`, `tasks/` or `tests/` in it
- [x] A test finds no npm download cache (`_cacache`) anywhere in the image
- [x] Each test fails when its change is undone (shown once, not kept)
- [x] tests/README.md lists them; TASK-011 and TASK-014's Human test plans point at them

## Out of scope

- Changing the `.dockerignore` or the npm steps themselves

## Human test plan

N/A — the task is the automated coverage itself; each test is shown to fail with its change undone.

## Implementation plan

_Drafted 2026-12-28._

1. `tests/image-size.bats`: (a) build a throwaway image `FROM $IMAGE` with `COPY . /ctx` from the repo root, with a probe `.env.bats-probe` file created for the run and removed in teardown, and list `/ctx`; (b) `find / -xdev -type d -name _cacache` in the image prints nothing.
2. Prove each fails: build-context test with `.dockerignore` moved aside; cache test against an image built without `npm cache clean` in one step (or a container where a `_cacache` dir is created).
3. tests/README.md row; point TASK-011 and TASK-014's plans at the tests.

## Outcome

- `tests/image-size.bats`: the build-context test builds `FROM $IMAGE` with `COPY . /ctx` (relative context, since Git Bash hands docker an unconverted `/c/...` path) and a probe `.env.bats-probe-<pid>` file; the cache test looks for `_cacache` anywhere in the image. Both pass on the current image.
- Proven to fail: with `.dockerignore` moved aside the context test reported `.git`; against an image with a `/root/.npm/_cacache` directory added, the cache test failed.
