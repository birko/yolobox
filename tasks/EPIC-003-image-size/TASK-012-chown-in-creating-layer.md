---
id: TASK-012
parent: EPIC-003
feature: FEATURE-003
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: cancelled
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
pr: null
github-issue: null
jira-key: null
---

# Set ownership in the layer that creates the files

## Context

FEATURE-003 D2 (part). The Dockerfile runs `chown -R` on the user's home in later RUN steps (after `COPY home/yolo/`, after the extension installs, in the SSH-keys step), which rewrites every file into a new layer and stores it twice. Use `COPY --chown` and set ownership in the same RUN that creates the files, so no step re-owns content from an earlier layer. Behaviour must not change: the user still owns its home. Record the saving.

Upstream-neutral: offer back.

## Acceptance criteria

- [ ] No RUN step re-owns files created by an earlier step
- [ ] In the built image every file under the user's home is owned by the user, as before
- [ ] Size before/after recorded in `docs/image-size.md`; `docs/specs/box-image.md` regenerated (no behavioural diff expected)

## Out of scope

- Runtime ownership handling in `entrypoint.sh`

## Human test plan

- [ ] `docker run --rm yoloimage find /home/yolo ! -user yolo` prints nothing

## Implementation plan

_Populated by `/tasks plan TASK-012` — leave empty until then._

> Cancelled 2026-12-02 — TASK-010 measured the duplication at ~0.3 MB (files are already created by the right user), so there is nothing worth saving; see docs/image-size.md.
