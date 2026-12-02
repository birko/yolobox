---
id: TASK-001
parent: null
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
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

- [x] After rebuilding the image with a different `PI_SUBAGENTS_REF` (or a changed shipped skill), a container started on an existing workspace runs the new extension / skill
- [x] User and runtime state under `~/.pi` (models.json, sessions, auth, generated config.json files) survives the same rebuild unchanged
- [x] Skills or extensions the user added themselves under the persisted `~/.pi` are not deleted
- [x] First start on an empty workspace behaves as today
- [x] `docs/specs/box-startup.md` regenerated and its diff reviewed

## Out of scope

- The same question for `.claude` (the image ships nothing there today)
- FEATURE-001's installer itself

## Human test plan

- [x] Build the image, start a box on a fresh workspace, note `cat ~/.pi/agent/extensions/pi-subagents/package.json | jq .version`; rebuild with a different `PI_SUBAGENTS_REF`, recreate the container on the same workspace → the version reflects the new ref, and `~/.pi/agent/models.json` is unchanged
  - **Passed 2026-12-02** (run by the owner on their Docker Compose box, via `docker exec`): pi-subagents has no `package.json` and only one commit, so a changed shipped skill stood in for a new ref — a line added to `home/yolo/.pi/agent/skills/tdd/SKILL.md`, `docker compose up -d --build --force-recreate` → the log showed `refreshing image-owned ~/.pi content`, the line appeared in the box, `models.json` md5 unchanged (`427c8dc6…`).
- [x] Create `~/.pi/agent/skills/my-own/SKILL.md` in the box, rebuild and recreate → it is still there
  - **Passed 2026-12-02** (same run): `my-own/SKILL.md` still printed `test` after the rebuild.

## Outcome

`entrypoint.sh`: when a new container finds an existing `/workspace/.home/.pi`, `refresh_shipped_pi` copies the image's `~/.pi/agent/extensions/*` and `~/.pi/agent/skills/*` into it (an extension keeps its `config.json`, symlinks are left alone), removes items the previous `.yolobox-shipped` list named that the image no longer ships, and skips everything when the metadata stamp matches (same image recreated). First start writes the list and stamp.
Regression test `tests/pi-refresh.bats` (5 tests, real containers on a shared volume): green with the fix, tests 1 and 3 fail on the pre-fix image. CI now runs `npx bats@1.13.0 tests/` after its build. Human test plan passed on the owner's box.
Spec `docs/specs/box-startup.md` updated (scenario *Recreated container* changed, requirement *Refresh image-owned ~/.pi content* added); README changelog, AGENTS.md Testing line and tests/README updated.
Not changed: `.tmux` has the same freeze (TPM plugins from the first image); left as is, it ships no updates today.

## Implementation plan

_Drafted 2026-12-02 at pick; two choices settled by the owner the same day: an edited shipped skill is replaced by the image's version, and items an older image shipped but a newer one no longer does are removed, tracked by a shipped list._

**Image-owned content** = every direct child of `~/.pi/agent/extensions/` and `~/.pi/agent/skills/` in the image. Everything else under `~/.pi` (models.json, sessions, auth, the user's own skills, symlinks other installers made) is user/runtime state and is never touched.

1. `entrypoint.sh`, `link_persisted_item`: for `.pi` only, when `/workspace/.home/.pi` already exists and the home path is still the image's real directory (a new container), call `refresh_shipped_pi <image copy> <persisted copy>` before the image copy is removed. A restart of the same container finds a symlink and does nothing.
2. `refresh_shipped_pi`:
   - skip entirely when a metadata stamp of the image copy (paths, sizes, mtimes, hashed) equals the one stored in `.pi/.yolobox-shipped-stamp` — the same image recreated again, so no 200+ MB copy on every recreate;
   - for each image-owned item: if the persisted path is a symlink (e.g. a lifecycle skill linked by FEATURE-001), leave it; otherwise replace it with the image's copy, keeping an existing `config.json` in an extension (generated by the entrypoint);
   - read the previous `.pi/.yolobox-shipped` list; remove listed items the image no longer ships, unless they are symlinks; accept only names under `agent/extensions/` or `agent/skills/` with no `..`;
   - write the new list and stamp.
3. First start on an empty workspace: unchanged move, plus writing the list and stamp, so a later image can tell what was shipped.
4. A workspace adopted before this change has no list: the first refresh adds/replaces only, then writes the list.
5. Regression test `tests/pi-refresh.bats`: builds a throwaway image FROM the local yoloimage with one shipped skill changed and one removed, runs two containers on one temp workspace, asserts the change arrived, the removed skill is gone, models.json and a user skill survived.
6. `docs/specs/box-startup.md` regen; README changelog entry.
