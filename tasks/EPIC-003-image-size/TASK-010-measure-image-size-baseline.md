---
id: TASK-010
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
depends-on: []
blocks: [TASK-011, TASK-012, TASK-013, TASK-014, TASK-015, TASK-016, TASK-017]
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: []
pr: null
github-issue: null
jira-key: null
---

# Measure the image size baseline

## Context

FEATURE-003 D1. Before any slimming, build the image with default arguments and record the total size and the per-layer sizes from `docker history yoloimage` (and `docker image ls`), mapped to the Dockerfile step that made each layer. Record it in `docs/image-size.md` as the baseline table, with the commit, date and build arguments, and a section each later size task appends its before/after row to. Also record the size with `INSTALL_PI=false` so optional parts are visible.

The estimates in the FEATURE-003 decisions (.NET ~700 MB, chown duplication 100–300 MB, …) are unmeasured; this task replaces them with numbers.

## Acceptance criteria

- [ ] `docs/image-size.md` holds the total and per-step sizes for default args and for `INSTALL_PI=false`, with commit and date
- [ ] Each FEATURE-003 decision's estimate is confirmed or corrected in that file
- [ ] The file has a before/after log section other tasks append to

## Out of scope

- Changing the Dockerfile

## Human test plan

N/A — a measurement; the recorded numbers are checked by rebuilding at the same commit

## Implementation plan

_Populated by `/tasks plan TASK-010` — leave empty until then._
