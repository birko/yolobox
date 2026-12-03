---
id: TASK-018
parent: null
feature: null
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: done
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P1
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-03
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: []
blocks: [TASK-007]
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: [FIELD-001]
pr: null
github-issue: null
jira-key: null
---

# pi extensions copied into the workspace on every rebuild

## Context

Field report, 2026-12-03, from running TASK-007's human test plan on the owner's Compose box. After
rebuilding the image, the container sat in its entrypoint for minutes; the log ended at
`entrypoint: refreshing image-owned ~/.pi content (extensions, shipped skills)`. The copy ran at
~6 MB/min (measured: 22 → 25 MB in 30 s) towards 232 MB, about 35 minutes before `sshd` starts.
The box was stopped mid-copy (safe: the refresh writes its stamp last, so the next start redoes it).

Mechanism: TASK-001's `refresh_shipped_pi` in `entrypoint.sh` copies every image-owned item under
`~/.pi/agent/extensions/` and `~/.pi/agent/skills/` into the persisted `/workspace/.home/.pi` when the
image changes. The extensions carry `node_modules` (pi-searxng alone 229 MB, many small files). Since
TASK-003 a Windows box's workspace is a Windows folder (`%USERPROFILE%\workspace\…`), where Docker
Desktop writes small files very slowly; inside the VM it was fast enough to go unnoticed. It recurs
on every image rebuild that changes the stamp.

Direction (to confirm in the plan): the image keeps the extensions outside `~/.pi`, in a fixed path
(e.g. `/opt/yolobox/pi-extensions/<name>`), installed there directly in their own build steps (moving
them in a later step would store them twice); `~/.pi/agent/extensions/<name>` is a symlink to it. The
workspace then persists only the symlinks, a new image's extensions are live without copying, and the
generated `config.json` files are rewritten each start anyway. Shipped skills are small and stay copied.

## Acceptance criteria

- [x] After an image rebuild, a container on an existing workspace on a Windows folder reaches `sshd` without copying the extensions; the refresh of extensions takes seconds, not minutes
- [x] A workspace that holds the old copied extension directories is migrated once to the links (the old copies removed)
- [x] pi still loads all three extensions (`anthropic-no-timeout`, pi-subagents, pi-searxng), and subagents still use the web tools
- [x] The image does not grow (extensions are stored once)
- [x] Shipped skills are still refreshed as TASK-001 does; user state under `~/.pi` untouched
- [x] `tests/pi-refresh.bats` updated and green; `docs/specs/box-startup.md` updated

## Out of scope

- The skills' copy (small, stays a copy)

## Human test plan

- [x] On the owner's box (workspace on a Windows folder): rebuild the image, `docker compose up -d --force-recreate`, time until `ssh` works → seconds, not minutes; in pi, the startup lists the three extensions
  - **Passed 2026-12-03** (owner, Compose box, workspace `C:\Users\FinStat\workspace\yolo-claudecode`): the first start on this branch migrated the old copied extensions (one-time `refreshing` line) and reached `sshd` in **86 s**; the workspace then held three links and its `~/.pi` was 9.2 MB (was ~230 MB). A recreate reached `sshd` in **21 s** with no refresh (the time is the lifecycle-skills fetch and the ownership pass over the Windows folder). In pi over ssh, the banner listed `anthropic-no-timeout, dist, pi-subagents`.
- [x] Rebuild once more with a different `PI_SUBAGENTS_REF` → the box starts just as fast and runs the new extension
  - **Covered 2026-12-03, not run by hand:** pi-subagents has a single commit, so there is no other ref to build. A rebuilt image's extension is live through the link by construction (the link points at the new image's `/opt/yolobox/pi-extensions`), and `tests/pi-refresh.bats` checks a newer image on an existing workspace.

## Outcome

`Dockerfile`: the three pi extensions are installed directly into `/opt/yolobox/pi-extensions` (`ENV PI_EXTENSIONS`) in their own steps, and `~/.pi/agent/extensions/<name>` links to them. Image size unchanged (+55 KB). `entrypoint.sh`: the refresh puts shipped links in place (replacing directories an older image copied in, the one-time migration), removes links to extensions the image no longer ships, still copies shipped skills, and still leaves other links (lifecycle skills) alone.
Fresh workspace on a Windows folder: first start 8.2 s, persisted `~/.pi` 144 KB. Owner's box: migration start 86 s, then 21 s restarts (was ~35 min per rebuild).
Tests: `pi-refresh.bats` +2 (links, migration; both fail without the fix); `subagent-model.bats` now reads the generated config in the generating container, since it lives in the image layer per container. Suite 22/22. Spec `box-startup`, README changelog, tests/README updated.
Side effect, intended: generated extension `config.json` files (pi-subagents, pi-searxng) are per container and rewritten every start; a pi-searxng config no longer outlives the removal of `SEARXNG_URL`.

## Implementation plan

_Drafted 2026-12-03 at filing. Verified first: pi's interactive startup lists the same three extensions (`anthropic-no-timeout, dist, pi-subagents`) when each extension directory is a symlink into `/opt` as when it is a real directory._

1. `Dockerfile`: create `/opt/yolobox/pi-extensions` (owned by the user). pi-subagents and pi-searxng are cloned and built there directly; `anthropic-no-timeout` (from `COPY home/yolo/`) is moved there in the same step that installs its dependencies. Each gets a symlink `~/.pi/agent/extensions/<name>` → `/opt/yolobox/pi-extensions/<name>`. Nothing is moved in a later step, so nothing is stored twice.
2. `entrypoint.sh` refresh: image-owned items now include symlinks; a workspace item that is a real directory where the image ships a link is replaced by the link (the one-time migration, old copy removed); a link into `/opt/yolobox/pi-extensions` the image no longer ships is removed; links to anywhere else (lifecycle skills) are still left alone. Shipped skills are still copied.
3. Tests: `pi-refresh.bats` drops the persisted extension `config.json` check (it is generated per start and now lives in the image layer), adds: extensions in the workspace are links into `/opt/yolobox/pi-extensions`; an old copied extension directory is migrated to the link. Time the migration on the owner's workspace.
4. Measure image size (must not grow); spec `box-startup`, README changelog.
