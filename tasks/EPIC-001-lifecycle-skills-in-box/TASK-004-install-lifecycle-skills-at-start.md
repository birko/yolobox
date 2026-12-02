---
id: TASK-004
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

- [x] `LIFECYCLE_SKILLS` unset or `false` → nothing is fetched or linked and the start log has no lifecycle line
- [x] `LIFECYCLE_SKILLS=true` on a fresh workspace → the repo is cloned to `/workspace/.home/project-lifecycle-skills` and `~/.claude/skills/<name>` and `~/.pi/agent/skills/<name>` are symlinks into it, owned by the user
- [x] On a later start the clone is updated, not re-cloned, and existing links stay valid
- [x] `LIFECYCLE_SKILLS_REPO` / `LIFECYCLE_SKILLS_REF` select another repo or a fixed ref
- [x] With the network down, the container still starts, the warning and the retry command are printed, and `lifecycle-skills-update` later succeeds once the network is back
- [x] README, `.env.example`, `.env.wsl.example`, `docker-compose.yml` and `yolobox-wslc.ps1` carry the three variables; `docs/specs/box-startup.md` regenerated

## Out of scope

- Name clashes with skills pi already ships (separate task)
- Birko-specific skills (FEATURE-001 D6)

## Human test plan

- [x] Set `LIFECYCLE_SKILLS=true` in `.env`, `docker compose up -d --build`, ssh in → `ls -l ~/.claude/skills` shows links into `/workspace/.home/project-lifecycle-skills/skills`; `claude` lists e.g. `/tasks`
  - **Passed 2026-12-02** (owner, Compose box, `LIFECYCLE_SKILLS` set in the PowerShell session, `docker exec` instead of ssh): `~/.claude/skills` listed all 17 lifecycle skills; log `cloned https://github.com/birko/project-lifecycle-skills at e403762`.
- [x] Recreate the container → log shows an update, not a clone; skills still work
  - **Passed 2026-12-02** (same box): log `lifecycle-skills-update: updated … at e403762`.
- [x] Start with the network blocked (e.g. a wrong `LIFECYCLE_SKILLS_REPO`) → box starts, warning + retry command printed; fix the variable, run `lifecycle-skills-update` → skills appear
  - **Failed 2026-12-02:** run by hand, the command asked for a GitHub username and password (GitHub answers a missing repository with an auth challenge), and after fixing `/etc/yolobox/lifecycle-skills.env` it still used the bad repository, because a `docker exec` shell inherits the container's environment and the environment won over the file → fixed in this task (`GIT_TERMINAL_PROMPT=0`; the settings file now wins), test 4 sharpened to retry with the environment kept.
  - **Passed 2026-12-02** (re-run on the rebuilt box): start with the bad repository → box up, warning and retry line in the log; manual retry fails at once without a prompt; after the `sed` fix, `updated https://github.com/birko/project-lifecycle-skills at e403762`.

## Outcome

New command `lifecycle-skills-update` (`/usr/local/bin`): clones the lifecycle skills repository into `/workspace/.home/project-lifecycle-skills` or updates it, checks out `LIFECYCLE_SKILLS_REF` detached, runs `install.sh` and (with pi) `pi-install.sh`, never prompts for credentials, and reads `/etc/yolobox/lifecycle-skills.env` before its environment. `entrypoint.sh` writes that file and runs the command when `LIFECYCLE_SKILLS=true`; a failure warns, names the retry command and lets the box start.
Settings passed by `docker-compose.yml` and `yolobox-wslc.ps1`, documented in both env templates and a README section + changelog. New convention recorded in AGENTS.md (settings for hand-run commands go to `/etc/yolobox/<name>.env`).
Tests: `tests/lifecycle-skills.bats` (7, fake repo, no network); full suite 12/12. One live run against GitHub linked 17 skills for Claude and pi. Human test plan passed after two fixes it surfaced (credential prompt, settings precedence).
Specs: `box-startup` (new requirement; script mapped to the area), `launchers` and `box-image` one sentence each.
Known until TASK-005: pi's installer skips `grill-me`, `tdd`, `code-review` with a warning on every start.

## Implementation plan

_Drafted 2026-12-02 at pick (plan default; no grill — FEATURE-001's decisions settle the behaviour)._

1. **`lifecycle-skills-update`** (new; source `home/yolo/.local/bin/`, installed to `/usr/local/bin` like `deepseek_override`, so non-login shells and agents find it). Runs as the container user (re-execs itself through `su` when started as root).
   - Settings: `LIFECYCLE_SKILLS_REPO` (default `https://github.com/birko/project-lifecycle-skills`), `LIFECYCLE_SKILLS_REF` (default: the repo's default branch), clone dir `/workspace/.home/project-lifecycle-skills`. Read from the environment, else from `/etc/yolobox/lifecycle-skills.env`, which the entrypoint writes each start — SSH sessions do not inherit the container's environment, so a manual retry would otherwise not know a custom repo or ref.
   - No clone yet → `git clone`; clone present → point `origin` at the configured repo and `git fetch`. Then check out the ref detached (branch → `origin/<ref>`, else tag/SHA; empty → `origin/HEAD`).
   - Run `install.sh` (Claude) and, when `pi` is installed, `pi-install.sh`; their per-skill lines are suppressed, warnings (stderr) pass through; one summary line with the commit.
   - Any failure → non-zero exit with the reason on stderr.
2. **`entrypoint.sh`**: after the `/workspace/.home` links and ownership are settled, when `LIFECYCLE_SKILLS=true`: write `/etc/yolobox/lifecycle-skills.env`, run the command as the user; on failure print `entrypoint: warning - lifecycle skills not updated` and `run 'lifecycle-skills-update' in the box to retry`, and continue.
3. **Launchers/docs**: the three variables in `docker-compose.yml` (environment), `yolobox-wslc.ps1` (runtime vars), `.env.example`, `.env.wsl.example`; README section + changelog.
4. **Test** `tests/lifecycle-skills.bats` against a fake skills repo on the test volume (no network): off by default; first start clones and links into `~/.claude/skills`; a later start updates (new skill appears) without re-cloning; `LIFECYCLE_SKILLS_REF` pins a commit; a bad repo leaves the container starting with the warning, and `lifecycle-skills-update` succeeds after the setting is fixed.
5. Spec `docs/specs/box-startup.md` (new requirement) and `docs/specs/launchers.md` (variables passed) regen.
