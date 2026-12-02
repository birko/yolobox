---
id: TASK-001
parent: null
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: todo
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P1
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-02
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: []
blocks: []
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: [SH-001]
pr: null
github-issue: null
jira-key: null
---

# Image updates to ~/.pi never reach an existing workspace

## Context

Found by the first `/specs regen --all` (2026-12-02), specced as-is in `docs/specs/box-startup.md`
§ *Persist selected home items in the workspace* (scenario *Recreated container with an existing
workspace*).

`entrypoint.sh` `link_persisted_item` (around lines 77–103) persists `.pi`, `.claude`, `.tmux` and
others under `/workspace/.home`. On the first start it moves the image's copy there; on every later
start, when `/workspace/.home/<item>` already exists, it runs `rm -rf "$src"` on the image's copy and
symlinks the old persisted copy in its place.

For `.pi` that means everything the image installs under `~/.pi/agent/` — the pi-subagents and
pi-searxng extension clones (built from `PI_SUBAGENTS_REF` / `PI_SEARXNG_REF`), the bundled
`anthropic-no-timeout` extension and its `node_modules`, and the shipped skills in
`home/yolo/.pi/agent/skills/` — is frozen at whatever the **first** image put there. Rebuilding the
image with a newer extension ref or a changed skill has no effect on any workspace that already
started once. The same applies to `.tmux` (TPM install).

Mixed ownership is the hard part: `~/.pi/agent/` holds both image-owned content (extensions,
shipped skills) and user/runtime-owned state (`models.json`, sessions, auth, `config.json` files the
entrypoint generates). FEATURE-001 (lifecycle skills in the box) adds more links into
`~/.pi/agent/skills/` and must not be broken by the fix.

## Acceptance criteria

- [ ] After rebuilding the image with a different `PI_SUBAGENTS_REF` (or a changed shipped skill), a container started on an existing workspace runs the new extension / skill
- [ ] User and runtime state under `~/.pi` (models.json, sessions, auth, generated config.json files) survives the same rebuild unchanged
- [ ] Skills or extensions the user added themselves under the persisted `~/.pi` are not deleted
- [ ] First start on an empty workspace behaves as today
- [ ] `docs/specs/box-startup.md` regenerated and its diff reviewed

## Out of scope

- The same question for `.claude` (the image ships nothing there today)
- FEATURE-001's installer itself

## Human test plan

- [ ] Build the image, start a box on a fresh workspace, note `cat ~/.pi/agent/extensions/pi-subagents/package.json | jq .version`; rebuild with a different `PI_SUBAGENTS_REF`, recreate the container on the same workspace → the version reflects the new ref, and `~/.pi/agent/models.json` is unchanged
- [ ] Create `~/.pi/agent/skills/my-own/SKILL.md` in the box, rebuild and recreate → it is still there

## Implementation plan

_Populated by `/tasks plan TASK-001` — leave empty until then._
