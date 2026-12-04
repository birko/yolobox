---
id: TASK-009
parent: EPIC-002
feature: FEATURE-002
# status — one of: todo, in-progress, verify (code done, sign-off pending), done, cancelled
status: verify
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
- [x] README documents local, remote-server and jump-host access, and that no port is published
- [ ] Two boxes side by side can use different `BROWSER_PORT` values

## Out of scope

- Changing `yolobox-redeploy.sh` (it does not connect)

## Human test plan

- [ ] `.\yolobox-wslc.ps1 -Connect`, run `browser-start` in the session → `http://localhost:6080` on the PC shows the browser
- [ ] From another machine: `ssh -p <port> -L 6080:localhost:6080 yolo@<server>` → same result

## Outcome

`yolobox-wslc.ps1` takes `-BrowserPort` (else the `BROWSER_PORT` setting, else 6080). For a box configured with `INSTALL_BROWSER=true`, `-Connect` adds `-L <BrowserPort>:localhost:6080`, and the `Ready:` output shows that line and the noVNC URL; without the browser stack the output is unchanged. README: watching locally, on a remote server, through a jump host (`-J`), with a `LocalForward` in `~/.ssh/config`; ports 6080 and 9222 are never published (Exposed Ports too); `BROWSER_PORT` in the wslc table and `.env.wsl.example`. Not in `.env.example`: Compose opens no SSH session, so the setting has nothing to configure there (docs-rule exception).

**Awaiting sign-off (2026-12-04).** The owner has no `wslc`, so the human test plan has not run. Checked instead: both PowerShell 7 and 5.1 parse the script; a dry run against a stand-in `wslc` printed `ssh -p … -L 6081:localhost:6080 yolo@localhost` and the 6081 noVNC URL with `INSTALL_BROWSER=true`, `BROWSER_PORT=6081`, and the old plain line without the browser stack. The same `ssh -L` tunnel was used throughout TASK-008's test on a Compose box. Owner chose to merge and keep the task in `verify` until someone runs the plan on a `wslc` machine and from a second machine.

## Implementation plan

_Drafted 2026-12-04 at pick._

1. `yolobox-wslc.ps1`: `-BrowserPort` (default the `BROWSER_PORT` setting, else 6080). When the box is built with `INSTALL_BROWSER=true`, `-Connect` adds `-L <BrowserPort>:localhost:6080` and the `Ready:` line shows the tunnel and the noVNC URL; without the browser stack nothing changes.
2. `BROWSER_PORT` goes into `.env.wsl.example` and the README's wslc variable table. Not into `.env.example`: it is a setting of the launcher's SSH session, and Compose opens none (docs-rule exception, noted in the outcome).
3. README, Browser stack section: watching from your PC, from a box on a remote server, through a jump host (`-J`), and a `~/.ssh/config` `LocalForward` example; ports 6080 and 9222 are never published. Exposed Ports says the same. Dated changelog entry.
4. No automated test: CI has no `wslc`. The script is parse-checked, and the human test plan covers `-Connect`.
