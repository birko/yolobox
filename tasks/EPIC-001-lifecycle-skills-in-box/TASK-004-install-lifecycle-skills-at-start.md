---
id: TASK-004
parent: EPIC-001
feature: FEATURE-001
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: todo
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P1
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-02
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: []
blocks: [TASK-005]
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: []
pr: null
github-issue: null
jira-key: null
---

# Install lifecycle skills at container start

## Context

FEATURE-001 D1, D2, D3, D5. When `LIFECYCLE_SKILLS=true` (default off), the container start fetches the public repository `LIFECYCLE_SKILLS_REPO` (default `https://github.com/birko/project-lifecycle-skills`) at `LIFECYCLE_SKILLS_REF` (default its default branch) into `/workspace/.home/project-lifecycle-skills` — clone on first start, fetch/checkout on later starts — and runs its `install.sh` (links into `~/.claude/skills`) and `pi-install.sh` (links into `~/.pi/agent/skills`) **as the container user**. Both installers are idempotent and link-only.

The same steps live in one command on the PATH, `lifecycle-skills-update`, which `entrypoint.sh` calls. A failure (no network, bad ref) never stops the container: the entrypoint prints `entrypoint: warning - lifecycle skills not updated: <reason>` and `run 'lifecycle-skills-update' to retry`, and keeps whatever was installed before.

`~/.claude` and `~/.pi` are symlinks into `/workspace/.home` (see `docs/specs/box-startup.md`), so the links land in the persisted dirs. Runtime env, not a build arg: the repo is fetched at start, not baked.

Docs rule (AGENTS.md): README incl. a dated `## Changelog` entry; any new variable or build argument also in `.env.example` and `.env.wsl.example`, and passed by `docker-compose.yml` and `yolobox-wslc.ps1`.

## Acceptance criteria

- [ ] `LIFECYCLE_SKILLS` unset or `false` → nothing is fetched or linked and the start log has no lifecycle line
- [ ] `LIFECYCLE_SKILLS=true` on a fresh workspace → the repo is cloned to `/workspace/.home/project-lifecycle-skills` and `~/.claude/skills/<name>` and `~/.pi/agent/skills/<name>` are symlinks into it, owned by the user
- [ ] On a later start the clone is updated, not re-cloned, and existing links stay valid
- [ ] `LIFECYCLE_SKILLS_REPO` / `LIFECYCLE_SKILLS_REF` select another repo or a fixed ref
- [ ] With the network down, the container still starts, the warning and the retry command are printed, and `lifecycle-skills-update` later succeeds once the network is back
- [ ] README, `.env.example`, `.env.wsl.example`, `docker-compose.yml` and `yolobox-wslc.ps1` carry the three variables; `docs/specs/box-startup.md` regenerated

## Out of scope

- Name clashes with skills pi already ships (separate task)
- Birko-specific skills (FEATURE-001 D6)

## Human test plan

- [ ] Set `LIFECYCLE_SKILLS=true` in `.env`, `docker compose up -d --build`, ssh in → `ls -l ~/.claude/skills` shows links into `/workspace/.home/project-lifecycle-skills/skills`; `claude` lists e.g. `/tasks`
- [ ] Recreate the container → log shows an update, not a clone; skills still work
- [ ] Start with the network blocked (e.g. a wrong `LIFECYCLE_SKILLS_REPO`) → box starts, warning + retry command printed; fix the variable, run `lifecycle-skills-update` → skills appear

## Implementation plan

_Populated by `/tasks plan TASK-004` — leave empty until then._
