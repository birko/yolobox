---
id: TASK-026
parent: null
feature: null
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
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: [FIELD-007]
pr: null
github-issue: null
jira-key: null
---

# Local files under home/yolo/ that git ignores still reach the image

## Context

Found 2026-12-28 while preparing TASK-025's upstream PR. `.gitignore` ignores local files under `home/yolo/`:
`.gitconfig`, `.config`, `.claude/`, `.claude.json` and `home/yolo/.pi/agent/extensions/*/node_modules/`. Those
are exactly the files someone would put there for a personal setup, and `.claude/` and `.claude.json` can hold a
Claude Code login, `.gitconfig` and `.config` other credentials. But `.dockerignore` does not exclude them, and the
Dockerfile's `COPY home/yolo/` copies the whole folder, so any such file lands in the image, against
AGENTS.md's *No credentials in the image or the repo*. Git hides them, so nothing shows it.

The owner's clone has none of these files today, so nothing has leaked. The same gap is in krivulcik/yolobox,
whose `.gitignore` carries the same entries.

## Acceptance criteria

- [x] `.dockerignore` keeps every path `.gitignore` ignores under `home/yolo/` out of the build context
- [x] A test puts each such file (with a probe value) into the build context and finds none of them in the image, and fails with the `.dockerignore` entries removed
- [x] Files the image needs from `home/yolo/` still arrive (the existing suites pass)

## Out of scope

- Offering the fix to krivulcik/yolobox: done through TASK-025's follow-up once this lands, or its own task

## Human test plan

N/A — the test builds with the probe files present and checks the image; a human adds nothing.

## Implementation plan

_Drafted 2026-12-28._

1. `.dockerignore`: add `home/yolo/.gitconfig`, `home/yolo/.config`, `home/yolo/.claude/`, `home/yolo/.claude.json` and `home/yolo/.pi/agent/extensions/*/node_modules/`, with a line saying they mirror `.gitignore`.
2. `tests/image-size.bats` already builds from the repo context; add a test (or a new `tests/build-context.bats` if it reads better) that writes probe files at those paths for the run, builds the real image, and checks `/home/yolo` holds none of them; remove the probes in teardown.
3. Prove it fails with the entries removed; README changelog entry under Security.

## Outcome

- `.dockerignore` now lists the five paths `.gitignore` ignores under `home/yolo/`, with a line pointing here.
- `tests/image-size.bats` gained a test that puts a probe at each path (only where nothing exists, removing only its own probes), builds `FROM $IMAGE` with `COPY . /ctx`, and finds none of them in `/ctx/home/yolo` while `.bash_history` is there. It checks the build context, which is what `COPY home/yolo/` copies from, so it covers the image without a full rebuild per run. It failed with the new entries removed (`.gitconfig` reached the context).
- Full suite on an image built from this branch: 61 of 61.
- Not changed here: no spec covers the `.dockerignore`, and `docs/specs/.map.yml` does not list it.
