---
id: TASK-009
parent: EPIC-002
feature: FEATURE-002
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: todo
# blocked: <reason> — set by /tasks block, never by hand; status stays as it is; /tasks unblock removes it
priority: P2
# assignee — one of: agent (default), unassigned, human, or an installed agent type's name; ai is read as agent, never written
assignee: agent
created: 2026-12-02
# depends-on: task or story ids this task waits for — see the tasks skill's slicing.md § Where the edges live
depends-on: [TASK-007]
blocks: []
# findings: ids this task remediates — from a review/audit/harvest/drill pass, or from ordinary
# field use with no pass behind it at all. Prefixes: see /tasks intake
findings: []
pr: null
github-issue: null
jira-key: null
---

# SSH tunnel to the browser view from launchers and README

## Context

FEATURE-002 D5. The browser view is reached only through the user's SSH connection: `ssh -L 6080:localhost:6080 …` from the PC, which works the same for a box on a remote server because SSH ends inside the box.

- `yolobox-wslc.ps1 -Connect` adds `-L <BROWSER_PORT>:localhost:6080` (host port default 6080, configurable via `BROWSER_PORT` in `.env.wsl` for side-by-side boxes) and the printed `Ready:` line shows it.
- README: a section for Compose/remote servers with the `ssh -L` line, a `~/.ssh/config` `LocalForward` example, and `-J` for a jump host.

Docs rule (AGENTS.md): README incl. a dated `## Changelog` entry; any new variable or build argument also in `.env.example` and `.env.wsl.example`, and passed by `docker-compose.yml` and `yolobox-wslc.ps1`.

## Acceptance criteria

- [ ] `.\yolobox-wslc.ps1 -Connect` opens an SSH session that also forwards the browser view port
- [ ] README documents local, remote-server and jump-host access, and that no port is published
- [ ] Two boxes side by side can use different `BROWSER_PORT` values

## Out of scope

- Changing `yolobox-redeploy.sh` (it does not connect)

## Human test plan

- [ ] `.\yolobox-wslc.ps1 -Connect`, run `browser-start` in the session → `http://localhost:6080` on the PC shows the browser
- [ ] From another machine: `ssh -p <port> -L 6080:localhost:6080 yolo@<server>` → same result

## Implementation plan

_Populated by `/tasks plan TASK-009` — leave empty until then._
