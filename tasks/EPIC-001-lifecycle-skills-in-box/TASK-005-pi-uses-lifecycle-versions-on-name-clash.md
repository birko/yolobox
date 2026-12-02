---
id: TASK-005
parent: EPIC-001
feature: FEATURE-001
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P1
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-02
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: [TASK-004]
blocks: []
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: []
pr: null
github-issue: null
jira-key: null
---

# pi uses lifecycle versions of clashing skills

## Context

FEATURE-001 D4. The image ships pi skills named `grill-me`, `tdd` and `code-review` in `~/.pi/agent/skills/` (from `home/yolo/.pi/agent/skills/`). `pi-install.sh` skips any name that already exists as a real directory, so today the shipped versions would win.

When `LIFECYCLE_SKILLS=true`, before `pi-install.sh` runs, `lifecycle-skills-update` moves every shipped skill whose name the lifecycle repo also provides into `~/.pi/agent/skills-disabled/` (set aside, not deleted), so the installer can link the lifecycle version. Computed from the repo's folder names, not a hard-coded list. Idempotent: a second run finds links, not directories, and moves nothing. With the option off nothing is moved.

Note: `~/.pi` is persisted, and TASK-001 (image updates to `~/.pi` never reach an existing workspace) changes how shipped content arrives there; whichever lands second must keep both behaviours.

Docs rule (AGENTS.md): README incl. a dated `## Changelog` entry; any new variable or build argument also in `.env.example` and `.env.wsl.example`, and passed by `docker-compose.yml` and `yolobox-wslc.ps1`.

## Acceptance criteria

- [x] With the option on, `~/.pi/agent/skills/grill-me`, `tdd`, `code-review` are links into the lifecycle repo, and the shipped versions sit in `~/.pi/agent/skills-disabled/`
- [x] Shipped skills with no lifecycle namesake are untouched
- [x] Re-running `lifecycle-skills-update` moves nothing and prints no warning about these names
- [x] With the option off, the shipped versions stay in place

## Out of scope

- Claude Code side (the image ships no Claude skills)

## Human test plan

- [x] Box with `LIFECYCLE_SKILLS=true` → in pi, `/skill grill-me` (or the skills list) shows the lifecycle version; `ls ~/.pi/agent/skills-disabled` lists the three shipped ones
  - **Passed 2026-12-02** (owner, Compose box): pi's startup skill list showed the lifecycle skills next to its own; `~/.pi/agent/skills/grill-me` was the link into the lifecycle clone.
- [x] Turn the option off and recreate → note what pi shows (expected: links remain until removed by hand; documented in README)
  - **Passed 2026-12-02** (same box): after turning it off and recreating, `grill-me` was still the lifecycle link; the README's loop restored `grill-me`, `tdd`, `code-review` as real directories.

## Outcome

`lifecycle-skills-update`: before `pi-install.sh`, every real directory in `~/.pi/agent/skills/` named like a skill in the clone's `skills/` or `skills-pi/` is moved to `~/.pi/agent/skills-disabled/` with one line each; links are left alone, so later runs move nothing.
Tests: `tests/lifecycle-skills.bats` now 8 (fake installers moved to `tests/fixtures/fake-skills-install.sh`, which skips existing directories like the real ones); suite 13/13, the new assertions fail without the change. Live against GitHub: first start set aside `grill-me`, `tdd`, `code-review` and pi got 20 links; second start quiet. README (behaviour + revert loop, verified on a live volume), changelog, spec `box-startup` updated. Human test plan passed on the owner's box.

## Implementation plan

_Drafted 2026-12-02 at pick (plan default; no grill — D4 settles the behaviour)._

1. `lifecycle-skills-update`, before `pi-install.sh`: for every skill folder in the clone's `skills/` and `skills-pi/` (the two trees `pi-install.sh` links), if `~/.pi/agent/skills/<name>` is a real directory (not a link), move it to `~/.pi/agent/skills-disabled/<name>` (replacing an older set-aside copy) and print one line per name. Links are left alone, so a second run moves nothing.
2. Interplay with TASK-001's refresh: it already skips symlinked skill names, so a newer image does not put the shipped version back over the link; the set-aside copy is not refreshed (it is out of use).
3. Test: the fake repo gains a skill named `tdd`; assert pi gets the link, `skills-disabled/tdd` holds the shipped skill, Claude gets the link too, and a second start prints no set-aside line. The fake `pi-install.sh` skips existing real directories, as the real one does.
4. README: replace the "skipped with a warning" note with what happens now and how to go back (remove the links, move the folders back) after turning the option off. Spec `box-startup` scenario *A name pi already ships* changes; changelog entry.
